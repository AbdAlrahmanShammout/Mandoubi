import { useState, type FormEvent, type ReactElement } from 'react';
import { approveInvoice, getInvoice, rejectInvoice, removeInvoiceItem, updateInvoiceItem } from '@/api/admin-api-client';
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
const INVOICE_NOTES_MAX_LENGTH = 500;
const MIN_PAID_QUANTITY = 1;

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
  const [drafts, setDrafts] = useState<Record<number, string>>({});
  const [notesOpen, setNotesOpen] = useState(false);
  const [approvalNotes, setApprovalNotes] = useState('');
  const [errorMessage, setErrorMessage] = useState('');
  const [isSaving, setIsSaving] = useState(false);
  const [statusLabel, tone] = invoiceStatusLabel(current.status);
  const activeReasons = reasons.filter((reason) => reason.status === 'ACTIVE');
  const lines = current.items.map((item) => ({ item, availability: readLineAvailability(item, products, warehouses) }));
  const shortCount = lines.filter((line) => line.availability.isShort).length;
  const canEdit = current.status === 'PENDING';
  const refresh = (next?: InvoiceRecord): void => {
    if (next) {
      setDrafts({});
    }
    loaded.reload();
    onChanged();
  };
  const saveQuantity = async (item: InvoiceItemRecord, rawValue = drafts[item.id] ?? String(item.paidQuantity)): Promise<InvoiceRecord | null> => {
    const paidQuantity = readPaidQuantity(rawValue);
    if (paidQuantity === null) {
      setErrorMessage('الكمية المدفوعة يجب أن تكون عدداً صحيحاً أكبر من صفر.');
      return null;
    }
    if (paidQuantity === item.paidQuantity) {
      return current;
    }
    setIsSaving(true);
    setErrorMessage('');
    try {
      const updated = await updateInvoiceItem(current.id, item.id, { paidQuantity });
      refresh(updated);
      return updated;
    } catch (error) {
      setErrorMessage(describeAdminError(error));
      return null;
    } finally {
      setIsSaving(false);
    }
  };
  const saveDrafts = async (): Promise<InvoiceRecord | null> => {
    let latest = current;
    for (const item of current.items) {
      const draft = readDraftValue(item.id, drafts[item.id] ?? String(item.paidQuantity));
      if (Number(draft) === item.paidQuantity) {
        continue;
      }
      const paidQuantity = readPaidQuantity(draft);
      if (paidQuantity === null) {
        setErrorMessage('الكمية المدفوعة يجب أن تكون عدداً صحيحاً أكبر من صفر.');
        return null;
      }
      setIsSaving(true);
      setErrorMessage('');
      try {
        latest = await updateInvoiceItem(latest.id, item.id, { paidQuantity });
      } catch (error) {
        setErrorMessage(describeAdminError(error));
        setIsSaving(false);
        return null;
      }
    }
    if (latest !== current) {
      refresh(latest);
    }
    setIsSaving(false);
    return latest;
  };
  const removeLine = async (item: InvoiceItemRecord): Promise<void> => {
    const accepted = await confirm({
      title: 'حذف العنصر من الفاتورة؟',
      body: `سيُحذف ${item.productName} من هذه الفاتورة قبل الموافقة.`,
      confirmLabel: 'حذف',
      danger: true,
    });
    if (!accepted) {
      return;
    }
    setIsSaving(true);
    setErrorMessage('');
    try {
      const updated = await removeInvoiceItem(current.id, item.id);
      refresh(updated);
    } catch (error) {
      setErrorMessage(describeAdminError(error));
    } finally {
      setIsSaving(false);
    }
  };
  const approve = async (): Promise<void> => {
    const latest = await saveDrafts();
    if (!latest) {
      return;
    }
    if (latest.isModified) {
      setApprovalNotes('');
      setNotesOpen(true);
      return;
    }
    const accepted = await confirm({
      title: 'الموافقة على الفاتورة؟',
      body: shortCount > 0 ? 'بعض الأسطر كميتها أكبر من المتاح في المستودع المسجّل على الفاتورة. الموافقة تحجز الكمية وقد يرفضها الخادم.' : 'ستُحجز كمية كل سطر من المستودع المسجّل على الفاتورة.',
      confirmLabel: 'موافقة',
    });
    if (!accepted) {
      return;
    }
    await submitApproval(latest.id);
  };
  const submitApproval = async (invoiceId: number, notes?: string): Promise<void> => {
    setIsSaving(true);
    setErrorMessage('');
    try {
      await approveInvoice(invoiceId, notes ? { notes } : {});
      setNotesOpen(false);
      setApprovalNotes('');
      refresh();
    } catch (error) {
      setErrorMessage(describeAdminError(error));
    } finally {
      setIsSaving(false);
    }
  };
  const confirmModifiedApproval = async (event: FormEvent<HTMLFormElement>): Promise<void> => {
    event.preventDefault();
    const notes = approvalNotes.trim();
    if (notes.length === 0) {
      setErrorMessage('اكتب سبب التعديل في الملاحظات قبل الموافقة.');
      return;
    }
    if (notes.length > INVOICE_NOTES_MAX_LENGTH) {
      setErrorMessage('الملاحظات أطول من 500 حرف.');
      return;
    }
    await submitApproval(current.id, notes);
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
      refresh();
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
          <p>{canEdit ? 'يمكن تعديل الكمية أو حذف عنصر قبل الموافقة. الأسعار تبقى كما أُرسلت.' : 'الأسعار والكميات لقطة محفوظة على الفاتورة.'}</p>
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
              {canEdit && <th className="cell-center">حذف</th>}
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
                <td className="numeric-cell cell-center">
                  {canEdit ? (
                    <input
                      className="invoice-qty-input"
                      data-invoice-item={item.id}
                      type="number"
                      min={MIN_PAID_QUANTITY}
                      step={1}
                      value={drafts[item.id] ?? String(item.paidQuantity)}
                      disabled={isSaving}
                      aria-label={`الكمية المدفوعة لـ ${item.productName}`}
                      onChange={(event) => setDrafts((currentDrafts) => ({ ...currentDrafts, [item.id]: event.target.value }))}
                      onBlur={(event) => void saveQuantity(item, event.currentTarget.value)}
                      onKeyDown={(event) => {
                        if (event.key === 'Enter') {
                          event.currentTarget.blur();
                        }
                      }}
                    />
                  ) : (
                    formatGroupedDecimal(item.paidQuantity)
                  )}
                </td>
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
                {canEdit && (
                  <td className="cell-center">
                    <button type="button" className="icon-action invoice-line-delete" aria-label={`حذف ${item.productName}`} disabled={isSaving || current.items.length === 1} onClick={() => void removeLine(item)}>
                      <Icon name="trash" size={15} />
                    </button>
                  </td>
                )}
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
      {current.notes && current.status !== 'PENDING' && current.status !== 'REJECTED' && (
        <div className="invoice-notes-readonly">
          <span>
            <Icon name="check" size={16} />
          </span>
          <div>
            <small>الملاحظات</small>
            <p>{current.notes}</p>
          </div>
        </div>
      )}
      {current.status !== 'PENDING' && current.status !== 'REJECTED' && (
        <InvoiceDispatch invoice={current} orderStatus={order.status} onChanged={() => { loaded.reload(); onChanged(); }} />
      )}
      {errorMessage && <p className="form-error invoice-action-error">{errorMessage}</p>}
      {notesOpen && (
        <div className="prototype-modal-backdrop">
          <section className="ds-dialog prototype-modal invoice-notes-dialog" role="dialog" aria-modal="true">
            <span className="dialog-icon">
              <Icon name="check" size={22} />
            </span>
            <h3>سبب تعديل الفاتورة</h3>
            <p>عُدّلت الفاتورة قبل الموافقة. اكتب الملاحظات ليظهر السبب في تطبيق الصيدلية.</p>
            <form onSubmit={(event) => void confirmModifiedApproval(event)}>
              <label className="field">
                الملاحظات
                <textarea value={approvalNotes} maxLength={INVOICE_NOTES_MAX_LENGTH} placeholder="سبب التعديل، حتى 500 حرف" onChange={(event) => setApprovalNotes(event.target.value)} />
              </label>
              <div>
                <button type="button" className="ds-btn ds-secondary" disabled={isSaving} onClick={() => setNotesOpen(false)}>
                  تراجع
                </button>
                <button type="submit" className="ds-btn ds-primary" disabled={isSaving}>
                  موافقة
                </button>
              </div>
            </form>
          </section>
        </div>
      )}
    </section>
  );
}

function formatInvoiceAmount(amount: string, currency: InvoiceItemRecord['currency']): string {
  return currency === 'SYP' ? formatSypAmount(amount) : formatGroupedDecimal(amount);
}

function readPaidQuantity(value: string): number | null {
  const paidQuantity = Number(value);
  if (!Number.isInteger(paidQuantity) || paidQuantity < MIN_PAID_QUANTITY) {
    return null;
  }
  return paidQuantity;
}

function readDraftValue(itemId: number, fallback: string): string {
  const input = document.querySelector(`input[data-invoice-item="${itemId}"]`);
  if (input instanceof HTMLInputElement && input.value.length > 0) {
    return input.value;
  }
  return fallback;
}
