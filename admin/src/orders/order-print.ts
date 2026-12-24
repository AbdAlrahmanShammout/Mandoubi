import type { InvoiceItemRecord, InvoiceRecord, MoneyTotal, OrderRecord, ProductCategory } from '@/api/api-types';
import { formatDateTime, formatGroupedDecimal } from '@/format/format-value';
import { formatMoney, invoiceStatusLabel, orderStatusLabel } from '@/orders/order-labels';

const PRINT_FRAME_CLEANUP_DELAY_MS = 60000;

const PRINT_CATEGORY_LABELS: Record<ProductCategory, string> = {
  NATIONAL_MEDICINE: 'أدوية وطنية',
  FOREIGN_MEDICINE: 'أدوية أجنبية',
  ACCESSORY: 'إكسسوارات',
};

const PRINT_STYLES = `
@page { size: A4; margin: 12mm; }
* { box-sizing: border-box; margin: 0; padding: 0; }
body { direction: rtl; font-family: 'Segoe UI', Tahoma, Arial, sans-serif; color: #141414; font-size: 12px; }
.doc-header { display: flex; justify-content: space-between; align-items: flex-end; border-bottom: 2px solid #141414; padding-bottom: 10px; }
.doc-brand b { font-size: 19px; display: block; }
.doc-brand small { color: #555; font-size: 10px; }
.doc-kind { text-align: left; }
.doc-kind b { font-size: 15px; display: block; }
.doc-kind small { color: #555; font-size: 10px; }
.doc-meta { display: grid; grid-template-columns: repeat(4, 1fr); gap: 8px; margin: 12px 0 4px; }
.doc-meta div { border: 1px solid #c9c9c9; padding: 6px 8px; }
.doc-meta small { display: block; color: #666; font-size: 9px; margin-bottom: 2px; }
.doc-meta b { font-size: 11px; }
.invoice-block { margin-top: 14px; }
.invoice-block > header { display: flex; justify-content: space-between; align-items: center; background: #f1f1f1; border: 1px solid #c9c9c9; border-bottom: 0; padding: 6px 8px; }
.invoice-block > header b { font-size: 12px; }
.invoice-block > header small { color: #444; font-size: 10px; }
table { width: 100%; border-collapse: collapse; }
th, td { border: 1px solid #adadad; padding: 5px 7px; text-align: right; font-size: 10.5px; }
th { background: #efefef; font-size: 10px; }
td.cell-number { text-align: center; }
tfoot td { font-weight: 700; background: #f7f7f7; }
.invoice-notes { margin-top: 8px; border: 1px solid #c9c9c9; padding: 6px 8px; font-size: 11px; }
.order-total { margin-top: 14px; border: 1px solid #141414; padding: 8px 10px; display: flex; justify-content: space-between; font-weight: 700; font-size: 13px; }
.signatures { display: flex; justify-content: space-between; gap: 40px; margin-top: 48px; }
.signatures span { flex: 1; border-top: 1px solid #141414; padding-top: 6px; text-align: center; font-size: 11px; color: #333; }
.doc-footer { margin-top: 20px; text-align: center; color: #666; font-size: 9.5px; }
`;

interface PrintOrderDocumentInput {
  readonly order: OrderRecord;
  readonly invoice?: InvoiceRecord;
}

/**
 * Opens the browser print dialog with a printable document for the whole
 * order, or for a single category invoice when one is given.
 */
export function printOrderDocument({ order, invoice }: PrintOrderDocumentInput): void {
  const invoices = invoice ? [invoice] : order.invoices;
  const documentKind = invoice ? `فاتورة #${invoice.id}` : `طلب #${order.id}`;
  const title = `مندوبي - ${documentKind} - ${order.pharmacyName}`;
  const body = [
    buildDocumentHeader(order, documentKind),
    buildOrderMeta(order),
    invoices.map((entry) => buildInvoiceBlock(entry)).join(''),
    invoice ? '' : buildOrderTotal(order.totals),
    buildSignatures(),
    buildDocumentFooter(),
  ].join('');
  const html = `<!doctype html><html dir="rtl" lang="ar"><head><meta charset="utf-8"><title>${escapeHtml(title)}</title><style>${PRINT_STYLES}</style></head><body>${body}</body></html>`;
  openPrintFrame(html);
}

function buildDocumentHeader(order: OrderRecord, documentKind: string): string {
  const [statusLabel] = orderStatusLabel(order.status);
  return `
<header class="doc-header">
  <div class="doc-brand"><b>مندوبي</b><small>Mandoubi · إدارة التوزيع الدوائي</small></div>
  <div class="doc-kind"><b>${escapeHtml(documentKind)}</b><small>حالة الطلب: ${escapeHtml(statusLabel)}</small></div>
</header>`;
}

function buildOrderMeta(order: OrderRecord): string {
  const printedAt = formatDateTime(new Date().toISOString());
  return `
<div class="doc-meta">
  <div><small>الصيدلية</small><b>${escapeHtml(order.pharmacyName)}</b></div>
  <div><small>معرّف الصيدلية</small><b>${order.pharmacyId}</b></div>
  <div><small>تاريخ الطلب</small><b>${escapeHtml(formatDateTime(order.createdAt))}</b></div>
  <div><small>تاريخ الطباعة</small><b>${escapeHtml(printedAt)}</b></div>
</div>`;
}

function buildInvoiceBlock(invoice: InvoiceRecord): string {
  const [statusLabel] = invoiceStatusLabel(invoice.status);
  const rows = invoice.items.map((item, index) => buildItemRow(item, index + 1)).join('');
  return `
<section class="invoice-block">
  <header>
    <b>فاتورة #${invoice.id} · ${PRINT_CATEGORY_LABELS[invoice.category]}</b>
    <small>الحالة: ${escapeHtml(statusLabel)} · ${escapeHtml(formatDateTime(invoice.createdAt))}</small>
  </header>
  <table>
    <thead>
      <tr><th>#</th><th>المنتج</th><th>الباركود</th><th>المدفوع</th><th>المجاني</th><th>الإجمالي</th><th>سعر الوحدة</th><th>مبلغ السطر</th></tr>
    </thead>
    <tbody>${rows}</tbody>
    <tfoot>
      <tr><td colspan="7">إجمالي الفاتورة</td><td>${buildMoneyList(invoice.totals)}</td></tr>
    </tfoot>
  </table>
  ${invoice.notes ? `<p class="invoice-notes">الملاحظات: ${escapeHtml(invoice.notes)}</p>` : ''}
</section>`;
}

function buildItemRow(item: InvoiceItemRecord, rowNumber: number): string {
  return `
<tr>
  <td class="cell-number">${rowNumber}</td>
  <td>${escapeHtml(item.productName)}</td>
  <td>${escapeHtml(item.barcode)}</td>
  <td class="cell-number">${formatGroupedDecimal(item.paidQuantity)}</td>
  <td class="cell-number">${formatGroupedDecimal(item.freeQuantity)}</td>
  <td class="cell-number">${formatGroupedDecimal(item.totalQuantity)}</td>
  <td>${escapeHtml(formatMoney(item.unitPrice, item.currency))}</td>
  <td>${escapeHtml(formatMoney(item.lineAmount, item.currency))}</td>
</tr>`;
}

function buildOrderTotal(totals: readonly MoneyTotal[]): string {
  return `<div class="order-total"><span>إجمالي الطلب</span><span>${buildMoneyList(totals)}</span></div>`;
}

function buildMoneyList(totals: readonly MoneyTotal[]): string {
  if (totals.length === 0) {
    return '—';
  }
  return totals.map((total) => escapeHtml(formatMoney(total.amount, total.currency))).join(' · ');
}

function buildSignatures(): string {
  return `
<div class="signatures">
  <span>توقيع المستودع</span>
  <span>توقيع السائق</span>
  <span>توقيع الصيدلية</span>
</div>`;
}

function buildDocumentFooter(): string {
  return '<p class="doc-footer">وثيقة مطبوعة من لوحة إدارة مندوبي. الأسعار والكميات لقطة من لحظة إرسال الطلب.</p>';
}

function escapeHtml(value: string): string {
  return value.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;').replace(/'/g, '&#39;');
}

function openPrintFrame(html: string): void {
  const frame = document.createElement('iframe');
  frame.style.position = 'fixed';
  frame.style.width = '0';
  frame.style.height = '0';
  frame.style.border = '0';
  frame.srcdoc = html;
  frame.onload = (): void => {
    const frameWindow = frame.contentWindow;
    if (!frameWindow) {
      frame.remove();
      return;
    }
    frameWindow.addEventListener('afterprint', () => frame.remove());
    window.setTimeout(() => frame.remove(), PRINT_FRAME_CLEANUP_DELAY_MS);
    frameWindow.focus();
    frameWindow.print();
  };
  document.body.append(frame);
}
