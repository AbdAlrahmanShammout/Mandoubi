import { useState, type FormEvent, type ReactElement } from 'react';
import { useParams } from 'react-router-dom';
import { getDriver, getDriverPosition, recordDriverSettlement } from '@/api/admin-api-client';
import { describeAdminError } from '@/api/admin-api-error';
import type { CurrencyHolding, DriverCollection, DriverDay, DriverPosition, DriverRecord, InvoiceCurrency } from '@/api/api-types';
import { PageBanner, useLoad } from '@/catalog/page-state';
import { Badge } from '@/components/badge';
import { useConfirm } from '@/components/confirm-dialog';
import { formatDateTime, formatGroupedDecimal, formatSypAmount, sumMoney } from '@/format/format-value';
import { formatMoney } from '@/orders/order-labels';
import { CatalogPage } from '@/shell/catalog-page';

interface DriverAccount {
  readonly driver: DriverRecord;
  readonly position: DriverPosition;
}

interface HandoverCurrencyOption {
  readonly value: InvoiceCurrency;
  readonly label: string;
}

const HANDOVER_CURRENCIES: readonly HandoverCurrencyOption[] = [
  { value: 'SYP', label: 'ليرة سورية' },
  { value: 'USD', label: 'دولار' },
];

/**
 * Driver position and a handover of whole collections.
 * Calls the admin driver and driver-settlement controllers.
 */
export function DriverSettlementPage(): ReactElement {
  const params = useParams();
  const driverId = Number(params.driverId);
  const isValid = Number.isInteger(driverId) && driverId > 0;
  const { data, errorMessage, isLoading, reload } = useLoad(isValid ? `driver-${driverId}` : 'driver-invalid', () => (isValid ? loadDriverAccount(driverId) : Promise.reject(new Error('invalid'))), (error) => (isValid ? describeAdminError(error) : ''));
  if (!isValid) {
    return (
      <CatalogPage crumb="الحسابات" title="سائق غير صالح" description="رقم السائق غير مقبول." actionLabel="الحسابات" actionTo="/accounts">
        <PageBanner message="رقم السائق غير صالح." />
      </CatalogPage>
    );
  }
  return (
    <CatalogPage crumb={`الحسابات / سائق ${driverId}`} title={data?.position.driverName ?? `سائق #${driverId}`} description="مبلغ التسليم يساوي التحصيلات المختارة. الخادم يسجّل وقت التسليم." actionLabel="الحسابات" actionTo="/accounts">
      <PageBanner message={errorMessage} onRetry={reload} />
      {isLoading && !data && (
        <div className="ds-empty">
          <b>جارٍ التحميل</b>
        </div>
      )}
      {data && <PositionBody driver={data.driver} position={data.position} onSaved={reload} />}
    </CatalogPage>
  );
}

function PositionBody({ driver, position, onSaved }: { readonly driver: DriverRecord; readonly position: DriverPosition; readonly onSaved: () => void }): ReactElement {
  return (
    <div className="detail-page">
      <section className="order-summary">
        <div className="summary-stat">
          <small>الحالة</small>
          <Badge tone={driver.status === 'ACTIVE' ? 'green' : 'red'}>{driver.status === 'ACTIVE' ? 'فعّال' : 'متوقف'}</Badge>
          <em>{driver.mobileNumber}</em>
        </div>
        <div className="summary-stat">
          <small>مسندة</small>
          <strong>{position.assignedCount}</strong>
        </div>
        <div className="summary-stat">
          <small>سُلّمت ومدفوعة</small>
          <strong>{position.deliveredPaidCount}</strong>
        </div>
        <div className="summary-stat">
          <small>سُلّمت وغير مدفوعة / لم تُسلّم</small>
          <strong>
            {position.deliveredUnpaidCount} / {position.notDeliveredCount}
          </strong>
        </div>
      </section>
      <div className="money-summary balance-pair">
        {HANDOVER_CURRENCIES.map((option) => (
          <HoldingCard key={option.value} holding={currencyHolding(position, option.value)} />
        ))}
      </div>
      <div className="handover-layout">
        <DriverDays days={position.days ?? []} />
        <HandoverForm position={position} onSaved={onSaved} />
      </div>
    </div>
  );
}

/**
 * One row per day: how many trips, and whether unsettled cash remains.
 */
function DriverDays({ days }: { readonly days: readonly DriverDay[] }): ReactElement {
  return (
    <section className="catalog-form-section driver-days">
      <h5>رحلات الأيام</h5>
      <p className="image-note">كل طلب مسند رحلة في يوم توصيله. المبلغ الزايد تحصيل لم يُسلَّم بعد.</p>
      {days.length === 0 && <p className="invoice-status-note">لا رحلات لهذا السائق.</p>}
      <div className="driver-day-list">
        {days.map((day) => (
          <div key={day.day} className="driver-day">
            <span>
              <b>{formatDay(day.day)}</b>
              <small>{tripLabel(day.tripCount)}</small>
            </span>
            <DayMoney day={day} />
          </div>
        ))}
      </div>
    </section>
  );
}

function DayMoney({ day }: { readonly day: DriverDay }): ReactElement {
  if (day.amounts.length === 0) {
    return <Badge tone="green">بدون مبلغ</Badge>;
  }
  return (
    <span className="driver-day-money">
      <Badge tone="red">في مبلغ</Badge>
      <small>{day.amounts.map((amount) => formatMoney(amount.amount, amount.currency)).join(' · ')}</small>
    </span>
  );
}

function formatDay(day: string): string {
  const [year, month, date] = day.split('-').map((part) => Number(part));
  return new Intl.DateTimeFormat('ar-SY', { dateStyle: 'medium', timeZone: 'UTC' }).format(new Date(Date.UTC(year, month - 1, date)));
}

function tripLabel(count: number): string {
  if (count === 1) {
    return 'رحلة واحدة';
  }
  if (count === 2) {
    return 'رحلتان';
  }
  return `${count} رحلات`;
}

function HandoverForm({ position, onSaved }: { readonly position: DriverPosition; readonly onSaved: () => void }): ReactElement {
  const confirm = useConfirm();
  const openCollections = position.collections.filter((collection) => !collection.settled);
  const currencies = [...new Set(openCollections.map((collection) => collection.currency))];
  const [currency, setCurrency] = useState<InvoiceCurrency>(currencies[0] ?? 'SYP');
  const [selected, setSelected] = useState<readonly number[]>([]);
  const [receiver, setReceiver] = useState('');
  const [savedAt, setSavedAt] = useState('');
  const [errorMessage, setErrorMessage] = useState('');
  const [isSaving, setIsSaving] = useState(false);
  const visible = openCollections.filter((collection) => collection.currency === currency);
  const chosen = visible.filter((collection) => selected.includes(collection.paymentId));
  const amount = sumMoney(chosen.map((collection) => collection.amount));
  const selectCurrency = (next: InvoiceCurrency): void => {
    if (next === currency) {
      return;
    }
    setCurrency(next);
    setSelected([]);
  };
  const toggle = (paymentId: number): void => {
    setSelected((current) => (current.includes(paymentId) ? current.filter((id) => id !== paymentId) : [...current, paymentId]));
  };
  const submit = async (event: FormEvent<HTMLFormElement>): Promise<void> => {
    event.preventDefault();
    if (chosen.length === 0) {
      setErrorMessage('اختر تحصيلاً واحداً على الأقل.');
      return;
    }
    if (receiver.trim().length < 2 || receiver.trim().length > 120) {
      setErrorMessage('اسم المستلم من حرفين حتى 120.');
      return;
    }
    setErrorMessage('');
    const accepted = await confirm({
      title: 'تسجيل تسليم السائق؟',
      body: `المبلغ ${formatMoney(amount, currency)} يغطي التحصيلات المختارة كاملة. لا يمكن تسليم التحصيل نفسه مرتين.`,
      confirmLabel: 'تسجيل التسليم',
    });
    if (!accepted) {
      return;
    }
    setIsSaving(true);
    setErrorMessage('');
    try {
      const settlement = await recordDriverSettlement({
        driverId: position.driverId,
        currency,
        amount,
        receivedByName: receiver.trim(),
        paymentIds: chosen.map((collection) => collection.paymentId),
      });
      setSavedAt(settlement.occurredAt);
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
      <h5>تسليم النقد</h5>
      <p className="image-note">يُرسل إلى متحكم تسويات السائقين. الوقت يُختم عند الحفظ ولا يُدخل يدوياً.</p>
      {savedAt && <p className="invoice-status-note">سُجّل التسليم في {formatDateTime(savedAt)}.</p>}
      <CurrencyCards collections={openCollections} currency={currency} onChange={selectCurrency} />
      <CollectionList collections={visible} selected={selected} onToggle={toggle} />
      <p className="full-payment-rule">المبلغ الكامل: {formatMoney(amount, currency)}</p>
      <label className="field">
        المستلم
        <input value={receiver} onChange={(event) => setReceiver(event.target.value)} />
      </label>
      {errorMessage && <p className="form-error">{errorMessage}</p>}
      <button type="submit" className="ds-btn ds-primary" disabled={isSaving || chosen.length === 0}>
        تسجيل التسليم
      </button>
    </form>
  );
}

function CollectionList({ collections, selected, onToggle }: { readonly collections: readonly DriverCollection[]; readonly selected: readonly number[]; readonly onToggle: (paymentId: number) => void }): ReactElement {
  if (collections.length === 0) {
    return <p className="invoice-status-note">لا توجد تحصيلات غير مسلّمة بهذه العملة.</p>;
  }
  return (
    <div className="selectable-invoices">
      <header>
        <span>تحصيلات لم تُسلَّم</span>
        <b>{selected.length}</b>
      </header>
      {collections.map((collection) => (
        <label key={collection.paymentId}>
          <input type="checkbox" checked={selected.includes(collection.paymentId)} onChange={() => onToggle(collection.paymentId)} />
          <span>
            <b>تحصيل #{collection.paymentId}</b>
            <small>فواتير {collection.invoiceIds.map((id) => `#${id}`).join('، ')}</small>
          </span>
          <strong>{formatMoney(collection.amount, collection.currency)}</strong>
        </label>
      ))}
    </div>
  );
}

/**
 * Side-by-side currency cards. Each card shows the unsettled collection total.
 */
function CurrencyCards({ collections, currency, onChange }: { readonly collections: readonly DriverCollection[]; readonly currency: InvoiceCurrency; readonly onChange: (currency: InvoiceCurrency) => void }): ReactElement {
  return (
    <div className="currency-cards" role="radiogroup" aria-label="العملة">
      {HANDOVER_CURRENCIES.map((option) => (
        <CurrencyCard key={option.value} option={option} collections={collections} currency={currency} onChange={onChange} />
      ))}
    </div>
  );
}

function CurrencyCard({ option, collections, currency, onChange }: { readonly option: HandoverCurrencyOption; readonly collections: readonly DriverCollection[]; readonly currency: InvoiceCurrency; readonly onChange: (currency: InvoiceCurrency) => void }): ReactElement {
  const matching = collections.filter((collection) => collection.currency === option.value);
  const isActive = currency === option.value;
  return (
    <button type="button" role="radio" aria-checked={isActive} className={isActive ? 'currency-card active' : 'currency-card'} onClick={() => onChange(option.value)}>
      <b>{option.label}</b>
      <strong>{formatMoney(sumMoney(matching.map((collection) => collection.amount)), option.value)}</strong>
      <small>{matching.length === 0 ? 'لا تحصيلات غير مسلّمة' : `${matching.length} تحصيل`}</small>
    </button>
  );
}

const HOLDING_CELLS: readonly { readonly key: keyof Pick<CurrencyHolding, 'collected' | 'handedOver' | 'held'>; readonly label: string; readonly emphasize: boolean }[] = [
  { key: 'collected', label: 'حُصّل', emphasize: true },
  { key: 'handedOver', label: 'سُلّم', emphasize: false },
  { key: 'held', label: 'متبقٍ', emphasize: true },
];

/**
 * Collected, handed over, and still held amounts in the statement strip.
 */
function HoldingCard({ holding }: { readonly holding: CurrencyHolding }): ReactElement {
  return (
    <article className="catalog-form-section balance-card">
      <h5>{holding.currency === 'USD' ? 'دولار' : 'ل.س'}</h5>
      <div className="balance-strip">
        {HOLDING_CELLS.map((cell) => (
          <div key={cell.key} className={cell.emphasize ? 'balance-cell emphasize' : 'balance-cell'}>
            <span>{cell.label}</span>
            <b>{formatHoldingAmount(holding[cell.key], holding.currency)}</b>
          </div>
        ))}
      </div>
    </article>
  );
}

function currencyHolding(position: DriverPosition, currency: InvoiceCurrency): CurrencyHolding {
  const found = position.holdings.find((holding) => holding.currency === currency);
  if (found) {
    return found;
  }
  return { currency, collected: '0.00', handedOver: '0.00', held: '0.00' };
}

function formatHoldingAmount(amount: string, currency: InvoiceCurrency): string {
  return currency === 'SYP' ? formatSypAmount(amount) : formatGroupedDecimal(amount);
}

async function loadDriverAccount(driverId: number): Promise<DriverAccount> {
  const [driver, position] = await Promise.all([getDriver(driverId), getDriverPosition(driverId)]);
  return { driver, position };
}
