import { useState, type FormEvent, type ReactElement } from 'react';
import { approveInvoice, getInvoice, rejectInvoice } from '@/api/admin-api-client';
import { describeAdminError } from '@/api/admin-api-error';
import type { InvoiceItemRecord, InvoiceRecord, OrderRecord, ProductRecord, RejectionReasonRecord, WarehouseRecord } from '@/api/api-types';
import { formatGroupedDecimal, formatSypAmount } from '@/format/format-value';
import { PageBanner, useLoad } from '@/catalog/page-state';
import { CategoryLabel } from '@/components/category-label';
import { Badge } from '@/components/badge';
import { DetailParts } from '@/components/detail-parts';
import { useConfirm } from '@/components/confirm-dialog';
import { Icon } from '@/components/icon';
import { InvoiceDispatch } from '@/orders/invoice-dispatch';
import { buildRejectInput, formatMoney, invoiceStatusLabel, readLineAvailability } from '@/orders/order-labels';
import { printOrderDocument } from '@/orders/order-print';

const CUSTOM_REASON_MAX_LENGTH = 500;

interface InvoiceReviewProps {
  readonly order: OrderRecord;
  readonly invoice: InvoiceRecord;
  readonly products: readonly ProductRecord[];
  readonly warehouses: readonly WarehouseRecord[];
  readonly reasons: readonly RejectionReasonRecord[];
  readonly onChanged: () => void;
}

/**
 * One category invoice: the submitted snapshot, the current availability at its stored warehouses, and the review decision.
 */
export function InvoiceReview({ order, invoice, products, warehouses, reasons, onChanged }: InvoiceReviewProps): ReactElement {
  const confirm = useConfirm();
  const loaded = useLoad(`invoice-${invoice.id}`, () => getInvoice(invoice.id), describeAdminError);
  const current = loaded.data ?? invoice;
  const [reasonId, setReasonId] = useState('');
  const [note, setNote] = useState('');
  const [errorMessage, setErrorMessage] = useState('');
  const [isSaving, setIsSaving] = useState(false);
  const [statusLabel, tone] = invoiceStatusLabel(current.status);
  const activeReasons = reasons.filter((reason) => reason.status === 'ACTIVE');
  const lines = current.items.map((item) => ({ item, availability: readLineAvailability(item, products, warehouses) }));
  const shortCount = lines.filter((line) => line.availability.isShort).length;
  const approve = async (): Promise<void> => {
    const accepted = await confirm({
      title: 'الموافقة على الفاتورة؟',
      body: shortCount > 0 ? 'بعض الأسطر كميتها أكبر من المتاح في المستودع المسجّل على الفاتورة. الموافقة تحجز الكمية وقد يرفضها الخادم.' : 'ستُحجز كمية كل سطر من المستودع المسجّل على الفاتورة.',
      confirmLabel: 'موافقة',
    });
    if (!accepted) {
      return;
    }
    setIsSaving(true);
    setErrorMessage('');
    try {
      await approveInvoice(current.id);
      loaded.reload();
      onChanged();
    } catch (error) {
      setErrorMessage(describeAdminError(error));
    } finally {
      setIsSaving(false);
    }
  };
  const reject = async (event: FormEvent<HTMLFormElement>): Promise<void> => {
    event.preventDefault();
    const customReason = note.trim();
    if (customReason.length > CUSTOM_REASON_MAX_LENGTH) {
      setErrorMessage('الملاحظة أطول من 500 حرف.');
      return;
    }
    setIsSaving(true);
    setErrorMessage('');
    try {
      await rejectInvoice(current.id, buildRejectInput(reasonId, customReason));
      setReasonId('');
      setNote('');
      loaded.reload();
      onChanged();
    } catch (error) {
      setErrorMessage(describeAdminError(error));
    } finally {
      setIsSaving(false);
    }
  };
  return (
    <section className="invoice-open phase-open-invoice">
      <header>
        <span>
          <span>فاتورة الفئة</span>
          <h5>
            #{current.id} <CategoryLabel kind={current.category} compact />
          </h5>
          <p>الأسعار والكميات لقطة من لحظة الإرسال، ولا تتغير إذا تغيّر المنتج لاحقاً.</p>
        </span>
        <strong>
          {current.totals.length === 0 ? '—' : (
            <DetailParts>
              {current.totals.map((total) => (
                <span key={total.currency}>{formatMoney(total.amount, total.currency)}</span>
              ))}
            </DetailParts>
          )}
        </strong>
        <Badge tone={tone}>{statusLabel}</Badge>
        <button type="button" className="ds-btn ds-secondary print-button" onClick={() => printOrderDocument({ order, invoice: current })}>
          <Icon name="printer" size={15} /> طباعة الفاتورة
        </button>
      </header>
      <div className="snapshot-banner">
        <Icon name="lock" size={16} />
        <span>
          <b>لقطة الفاتورة</b>
          <small>المستودع المعروض هو المستودع الذي خُزّن على السطر، حتى لو تغيّر المستودع الأساسي للمنتج بعد الإرسال.</small>
        </span>
      </div>
      <div className="line-table-wrap">
        <table className="line-table phase-line-table">
          <thead>
            <tr>
              <th>المنتج</th>
              <th>الباركود</th>
              <th className="cell-center">المدفوع</th>
              <th className="cell-center">المجاني</th>
              <th className="cell-center">الإجمالي</th>
              <th>سعر الوحدة</th>
              <th>سعر المستهلك</th>
              <th className="cell-center">العملة</th>
              <th>مبلغ السطر</th>
              <th className="cell-center">العرض</th>
              <th>المستودع المسجّل</th>
              <th className="cell-center">المتاح الآن</th>
            </tr>
          </thead>
          <tbody>
            {lines.map(({ item, availability }) => (
              <tr key={item.id}>
                <td>
                  <b>{item.productName}</b>
                </td>
                <td>
                  <span className="barcode">{item.barcode}</span>
                </td>
                <td className="numeric-cell cell-center">{formatGroupedDecimal(item.paidQuantity)}</td>
                <td className="numeric-cell cell-center">{formatGroupedDecimal(item.freeQuantity)}</td>
                <td className="numeric-cell cell-center">{formatGroupedDecimal(item.totalQuantity)}</td>
                <td className="numeric-cell">{formatInvoiceAmount(item.unitPrice, item.currency)}</td>
                <td className="numeric-cell">{formatInvoiceAmount(item.consumerUnitPrice, item.currency)}</td>
                <td className="cell-center">{item.currency === 'USD' ? 'USD' : 'ل.س'}</td>
                <td className="numeric-cell">{formatInvoiceAmount(item.lineAmount, item.currency)}</td>
                <td className="cell-center">{item.offerPaidUnits === null ? '—' : `${item.offerPaidUnits} + ${item.offerFreeUnits ?? 0}`}</td>
                <td>
                  <b>{availability.warehouseName}</b>
                  <small>#{item.primaryWarehouseId}</small>
                </td>
                <td className={availability.isShort ? 'stock-short cell-center' : 'cell-center'}>{availability.availableQuantity === null ? 'غير معروف' : formatGroupedDecimal(availability.availableQuantity)}</td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
      <PageBanner message={loaded.data ? '' : loaded.errorMessage} onRetry={loaded.reload} />
      {current.status === 'PENDING' && (
        <div className="invoice-actions phase-pending-actions">
          <div className="phase-action-heading">
            <div>
              <b>قرار المراجعة</b>
              <small>{shortCount > 0 ? `${shortCount} أسطر لا يكفي فيها المتاح في المستودع المسجّل.` : 'الموافقة تحجز الكمية من المستودع المسجّل على كل سطر.'}</small>
            </div>
            <button type="button" className="approve" disabled={isSaving} onClick={() => void approve()}>
              <Icon name="check" size={18} /> موافقة
            </button>
          </div>
          <div className="phase-action-forms">
          <form className="action-form expanded-action-form" onSubmit={(event) => void reject(event)}>
            <span>رفض الفاتورة</span>
            <label className="field">
              سبب جاهز
              <select value={reasonId} onChange={(event) => setReasonId(event.target.value)}>
                <option value="">بدون سبب جاهز</option>
                {activeReasons.map((reason) => (
                  <option key={reason.id} value={String(reason.id)}>
                    {reason.label}
                  </option>
                ))}
              </select>
            </label>
            <label className="field">
              ملاحظة
              <textarea value={note} maxLength={CUSTOM_REASON_MAX_LENGTH} placeholder="اختياري، حتى 500 حرف" onChange={(event) => setNote(event.target.value)} />
            </label>
            <small>يمكن الرفض بسبب جاهز، أو بملاحظة، أو بدون سبب. السبب والنص معاً مقبولان أيضاً.</small>
            <button type="submit" className="reject" disabled={isSaving}>
              رفض الفاتورة
            </button>
          </form>
          </div>
        </div>
      )}
      {current.status === 'REJECTED' && (
        <div className="rejection-readonly">
          <span>
            <Icon name="close" size={16} />
          </span>
          <div>
            <small>سبب الرفض</small>
            <b>{current.rejectionReasonLabel ?? 'بدون سبب جاهز'}</b>
            <p>{current.customReason ?? 'بدون ملاحظة'}</p>
          </div>
        </div>
      )}
      {current.status !== 'PENDING' && current.status !== 'REJECTED' && (
        <InvoiceDispatch invoice={current} orderStatus={order.status} onChanged={() => { loaded.reload(); onChanged(); }} />
      )}
      {errorMessage && <p className="form-error invoice-action-error">{errorMessage}</p>}
    </section>
  );
}

function formatInvoiceAmount(amount: string, currency: InvoiceItemRecord['currency']): string {
  return currency === 'SYP' ? formatSypAmount(amount) : formatGroupedDecimal(amount);
}

