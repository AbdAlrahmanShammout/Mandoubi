import { useState, type FormEvent, type ReactElement } from 'react';
import { useParams } from 'react-router-dom';
import { getPharmacyStatement, recordReceipt } from '@/api/admin-api-client';
import { describeAdminError } from '@/api/admin-api-error';
import type { CurrencyStatement, InvoiceCurrency, PaymentMethod, PharmacyStatement, UnpaidInvoice } from '@/api/api-types';
import { PageBanner, useLoad } from '@/catalog/page-state';
import { Badge } from '@/components/badge';
import { DetailParts } from '@/components/detail-parts';
import { useConfirm } from '@/components/confirm-dialog';
import { formatDateTime, formatGroupedDecimal, formatSypAmount, sumMoney } from '@/format/format-value';
import { formatMoney } from '@/orders/order-labels';
import { CatalogPage } from '@/shell/catalog-page';

const MAX_RECEIPT_INVOICES = 20;

interface ReceiptCurrencyOption {
  readonly value: InvoiceCurrency;
  readonly label: string;
}

const RECEIPT_CURRENCIES: readonly ReceiptCurrencyOption[] = [
  { value: 'SYP', label: 'ليرة سورية' },
  { value: 'USD', label: 'دولار' },
];

/**
 * Pharmacy statement and a receipt that covers whole unpaid invoices only.
 * Calls the admin pharmacy statement and receipts controllers.
 */
export function PharmacyStatementPage(): ReactElement {
  const params = useParams();
  const pharmacyId = Number(params.pharmacyId);
  const isValid = Number.isInteger(pharmacyId) && pharmacyId > 0;
  const { data, errorMessage, isLoading, reload } = useLoad(isValid ? `statement-${pharmacyId}` : 'statement-invalid', () => (isValid ? getPharmacyStatement(pharmacyId) : Promise.reject(new Error('invalid'))), (error) => (isValid ? describeAdminError(error) : ''));
  if (!isValid) {
    return (
      <CatalogPage crumb="الحسابات" title="صيدلية غير صالحة" description="رقم الصيدلية غير مقبول." actionLabel="الحسابات" actionTo="/accounts">
        <PageBanner message="رقم الصيدلية غير صالح." />
      </CatalogPage>
    );
  }
  return (
    <CatalogPage crumb={`الحسابات / صيدلية ${pharmacyId}`} title={data?.pharmacyName ?? `صيدلية #${pharmacyId}`} description="المبالغ تبقى بعملة الفاتورة. تاريخ الاستحقاق هو وقت التسليم." actionLabel="الحسابات" actionTo="/accounts">
      <PageBanner message={errorMessage} onRetry={reload} />
      {isLoading && !data && (
        <div className="ds-empty">
          <b>جارٍ التحميل</b>
        </div>
      )}
      {data && <StatementBody statement={data} onSaved={reload} />}
    </CatalogPage>
  );
}

function StatementBody({ statement, onSaved }: { readonly statement: PharmacyStatement; readonly onSaved: () => void }): ReactElement {
  return (
    <div className="detail-page">
      <div className="money-summary balance-pair">
        {BALANCE_CURRENCIES.map((currency) => (
          <BalanceCard key={currency} statement={currencyStatement(statement, currency)} />
        ))}
      </div>
      <div className="catalog-table-card">
        <div className="catalog-table-meta">
          <span>حركات الكشف</span>
          <StatementKindGuide />
        </div>
        <table className="orders-table">
          <thead>
            <tr>
              <th className="cell-center">النوع</th>
              <th>المبلغ</th>
              <th>الوقت</th>
              <th className="cell-center">الفاتورة</th>
              <th className="cell-center">الدفعة</th>
            </tr>
          </thead>
          <tbody>
            {statement.currencies.flatMap((currency) => currency.entries).map((entry, index) => (
              <tr key={`${entry.kind}-${entry.occurredAt}-${index}`}>
                <td className="cell-center">{entryKindLabel(entry.kind)}</td>
                <td>{formatMoney(entry.amount, entry.currency)}</td>
                <td>{formatDateTime(entry.occurredAt)}</td>
                <td className="cell-center">{entry.invoiceId ? `#${entry.invoiceId}` : '—'}</td>
                <td className="cell-center">{entry.paymentId ? `#${entry.paymentId}` : '—'}</td>
              </tr>
            ))}
          </tbody>
        </table>
        {statement.currencies.every((currency) => currency.entries.length === 0) && (
          <div className="ds-empty">
            <b>لا توجد حركات</b>
          </div>
        )}
      </div>
      <ReceiptForm statement={statement} onSaved={onSaved} />
    </div>
  );
}

function ReceiptForm({ statement, onSaved }: { readonly statement: PharmacyStatement; readonly onSaved: () => void }): ReactElement {
  const confirm = useConfirm();
  const currencies = uniqueCurrencies(statement.unpaidInvoices);
  const [currency, setCurrency] = useState<InvoiceCurrency>(currencies[0] ?? 'SYP');
  const [selected, setSelected] = useState<readonly number[]>([]);
  const [receiver, setReceiver] = useState('');
  const [method, setMethod] = useState<PaymentMethod>('CASH');
  const [errorMessage, setErrorMessage] = useState('');
  const [isSaving, setIsSaving] = useState(false);
  const visible = statement.unpaidInvoices.filter((invoice) => invoice.currency === currency);
  const chosen = visible.filter((invoice) => selected.includes(invoice.invoiceId));
  const amount = sumMoney(chosen.map((invoice) => invoice.amount));
  const selectCurrency = (next: InvoiceCurrency): void => {
    if (next === currency) {
      return;
    }
    setCurrency(next);
    setSelected([]);
  };
  const toggle = (invoiceId: number): void => {
    setSelected((current) => (current.includes(invoiceId) ? current.filter((id) => id !== invoiceId) : [...current, invoiceId]));
  };
  const submit = async (event: FormEvent<HTMLFormElement>): Promise<void> => {
    event.preventDefault();
    if (chosen.length === 0 || chosen.length > MAX_RECEIPT_INVOICES) {
      setErrorMessage('اختر من فاتورة واحدة حتى 20 فاتورة بعملة واحدة.');
      return;
    }
    if (receiver.trim().length < 2 || receiver.trim().length > 120) {
      setErrorMessage('اسم المستلم من حرفين حتى 120.');
      return;
    }
    setErrorMessage('');
    const accepted = await confirm({
      title: 'تسجيل الإيصال؟',
      body: `المبلغ ${formatMoney(amount, currency)} يغطي الفواتير المختارة كاملة. لا يُقبل دفع جزء من فاتورة.`,
      confirmLabel: 'تسجيل الإيصال',
    });
    if (!accepted) {
      return;
    }
    setIsSaving(true);
    setErrorMessage('');
    try {
      await recordReceipt({
        pharmacyId: statement.pharmacyId,
        currency,
        amount,
        receivedByName: receiver.trim(),
        paymentMethod: method,
        invoiceIds: chosen.map((invoice) => invoice.invoiceId),
      });
      setSelected([]);
      setReceiver('');
      onSaved();
    } catch (error) {
      setErrorMessage(describeAdminError(error));
    } finally {
      setIsSaving(false);
    }
  };
  return (
    <form className="catalog-form-section compact-entity-form" onSubmit={(event) => void submit(event)}>
      <h5>إيصال قبض</h5>
      <p className="image-note">يُرسل إلى متحكم الإيصالات. المبلغ يساوي مجموع الفواتير المختارة ولا يُعدَّل يدوياً.</p>
      <CurrencyCards invoices={statement.unpaidInvoices} currency={currency} onChange={selectCurrency} />
      <div className="selectable-invoices">
        <header>
          <span>فواتير سُلّمت ولم تُحصَّل</span>
          <b>{chosen.length}</b>
        </header>
        {visible.length === 0 && <p className="invoice-status-note">لا توجد فواتير مستحقة بهذه العملة.</p>}
        {visible.map((invoice) => (
          <label key={invoice.invoiceId}>
            <input type="checkbox" checked={selected.includes(invoice.invoiceId)} onChange={() => toggle(invoice.invoiceId)} />
            <span>
              <b>فاتورة #{invoice.invoiceId}</b>
              <small>
                <DetailParts>
                  <span>طلب #{invoice.orderId}</span>
                  <span>تسليم {formatDateTime(invoice.deliveredAt)}</span>
                  <span>استحقاق {formatDateTime(invoice.dueDate)}</span>
                </DetailParts>
              </small>
            </span>
            <strong>
              {formatMoney(invoice.amount, invoice.currency)} {invoice.overdue && <Badge tone="red">متأخر</Badge>}
            </strong>
          </label>
        ))}
      </div>
      <p className="full-payment-rule">المبلغ الكامل: {formatMoney(amount, currency)}</p>
      <label className="field">
        المستلم
        <input value={receiver} onChange={(event) => setReceiver(event.target.value)} />
      </label>
      <div className="payment-methods">
        <label className={`radio ${method === 'CASH' ? 'active' : ''}`}>
          <input type="radio" checked={method === 'CASH'} onChange={() => setMethod('CASH')} />
          نقداً
        </label>
        <label className={`radio ${method === 'BANK_TRANSFER' ? 'active' : ''}`}>
          <input type="radio" checked={method === 'BANK_TRANSFER'} onChange={() => setMethod('BANK_TRANSFER')} />
          تحويل
        </label>
      </div>
      {errorMessage && <p className="form-error">{errorMessage}</p>}
      <button type="submit" className="ds-btn ds-primary" disabled={isSaving || chosen.length === 0}>
        تسجيل الإيصال
      </button>
    </form>
  );
}

/**
 * Side-by-side currency cards. Each card shows the unpaid total for that currency.
 */
function CurrencyCards({ invoices, currency, onChange }: { readonly invoices: readonly UnpaidInvoice[]; readonly currency: InvoiceCurrency; readonly onChange: (currency: InvoiceCurrency) => void }): ReactElement {
  return (
    <div className="currency-cards" role="radiogroup" aria-label="العملة">
      {RECEIPT_CURRENCIES.map((option) => (
        <CurrencyCard key={option.value} option={option} invoices={invoices} currency={currency} onChange={onChange} />
      ))}
    </div>
  );
}

function CurrencyCard({ option, invoices, currency, onChange }: { readonly option: ReceiptCurrencyOption; readonly invoices: readonly UnpaidInvoice[]; readonly currency: InvoiceCurrency; readonly onChange: (currency: InvoiceCurrency) => void }): ReactElement {
  const matching = invoices.filter((invoice) => invoice.currency === option.value);
  const isActive = currency === option.value;
  return (
    <button type="button" role="radio" aria-checked={isActive} className={isActive ? 'currency-card active' : 'currency-card'} onClick={() => onChange(option.value)}>
      <b>{option.label}</b>
      <strong>{formatMoney(sumMoney(matching.map((invoice) => invoice.amount)), option.value)}</strong>
      <small>{matching.length === 0 ? 'لا فواتير مستحقة' : `${matching.length} فاتورة`}</small>
    </button>
  );
}

function uniqueCurrencies(invoices: readonly UnpaidInvoice[]): InvoiceCurrency[] {
  return [...new Set(invoices.map((invoice) => invoice.currency))];
}

const BALANCE_CURRENCIES: readonly InvoiceCurrency[] = ['SYP', 'USD'];

const BALANCE_CELLS: readonly { readonly key: keyof Pick<CurrencyStatement, 'openingBalance' | 'charges' | 'payments' | 'outstanding'>; readonly label: string; readonly emphasize: boolean }[] = [
  { key: 'openingBalance', label: 'افتتاحي', emphasize: true },
  { key: 'charges', label: 'قيود', emphasize: false },
  { key: 'payments', label: 'دفعات', emphasize: false },
  { key: 'outstanding', label: 'متبقي', emphasize: true },
];

/**
 * Currency totals in the same strip used for paid, free, and total quantities.
 */
function BalanceCard({ statement }: { readonly statement: CurrencyStatement }): ReactElement {
  return (
    <article className="catalog-form-section balance-card">
      <h5>{statement.currency === 'USD' ? 'دولار' : 'ل.س'}</h5>
      <div className="balance-strip">
        {BALANCE_CELLS.map((cell) => (
          <div key={cell.key} className={cell.emphasize ? 'balance-cell emphasize' : 'balance-cell'}>
            <span>{cell.label}</span>
            <b>{formatCurrencyAmount(statement[cell.key], statement.currency)}</b>
          </div>
        ))}
      </div>
    </article>
  );
}

function currencyStatement(statement: PharmacyStatement, currency: InvoiceCurrency): CurrencyStatement {
  const found = statement.currencies.find((item) => item.currency === currency);
  if (found) {
    return found;
  }
  return { currency, openingBalance: '0.00', charges: '0.00', payments: '0.00', outstanding: '0.00', entries: [] };
}

function formatCurrencyAmount(amount: string, currency: 'USD' | 'SYP'): string {
  return currency === 'SYP' ? formatSypAmount(amount) : formatGroupedDecimal(amount);
}

const STATEMENT_KINDS: readonly { readonly label: string; readonly text: string }[] = [
  { label: 'قيد', text: 'مبلغ فاتورة سُلّمت. يُضاف إلى حساب الصيدلية، ويظهر رقم الفاتورة. تاريخه هو وقت التسليم.' },
  { label: 'إيصال', text: 'سند قبض سجّلته الإدارة من الصيدلية، نقداً أو تحويلاً، ويغطي فواتير كاملة. يُنقص المتبقي ويظهر رقم الدفعة.' },
  { label: 'تحصيل سائق', text: 'مبلغ حصّله السائق من الصيدلية. يُنقص المتبقي مثل الإيصال، ويظهر رقم الدفعة.' },
];

/**
 * Small label whose descriptions appear only while the pointer is over it.
 */
function StatementKindGuide(): ReactElement {
  return (
    <span className="statement-kinds">
      <button type="button" className="statement-kinds-trigger">أنواع الحركات</button>
      <span className="statement-kinds-popup" role="tooltip">
        {STATEMENT_KINDS.map((kind) => (
          <span key={kind.label}>
            <b>{kind.label}</b>
            <small>{kind.text}</small>
          </span>
        ))}
      </span>
    </span>
  );
}

function entryKindLabel(kind: string): string {
  if (kind === 'CHARGE') {
    return 'قيد';
  }
  if (kind === 'DRIVER_COLLECTION') {
    return 'تحصيل سائق';
  }
  return 'إيصال';
}
