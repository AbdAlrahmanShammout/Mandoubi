import { InvoiceStatus } from '@/modules/invoice/enum/invoice-status.enum';
import { InvoiceCurrency } from '@/modules/product/enum/invoice-currency.enum';

/**
 * Arabic title and body stored on one in-app notification.
 */
export interface NotificationCopy {
  readonly title: string;
  readonly body: string;
}

/**
 * Copy for a pharmacy order that just reached the administration.
 */
export function orderSubmittedCopy(orderId: number): NotificationCopy {
  return { title: 'طلب جديد', body: `وصل الطلب ${orderId}` };
}

/**
 * Copy for an invoice the administration approved.
 */
export function invoiceApprovedCopy(invoiceId: number, notes?: string | null): NotificationCopy {
  if (notes) {
    return { title: 'تمت الموافقة على الفاتورة', body: `تمت الموافقة على الفاتورة ${invoiceId}. الملاحظات: ${notes}` };
  }
  return { title: 'تمت الموافقة على الفاتورة', body: `تمت الموافقة على الفاتورة ${invoiceId}` };
}

/**
 * Copy for an invoice the administration rejected.
 */
export function invoiceRejectedCopy(invoiceId: number): NotificationCopy {
  return { title: 'رُفضت الفاتورة', body: `رُفضت الفاتورة ${invoiceId}` };
}

/**
 * Copy for an invoice assigned to a driver.
 */
export function invoiceAssignedCopy(invoiceId: number): NotificationCopy {
  return { title: 'أُسندت فاتورة', body: `أُسندت الفاتورة ${invoiceId}` };
}

/**
 * Copy for a delivery status the pharmacy and administration should see.
 */
export function deliveryUpdatedCopy(invoiceId: number, status: InvoiceStatus): NotificationCopy {
  return { title: 'تحدّث التوصيل', body: `أصبحت الفاتورة ${invoiceId} ${invoiceStatusLabel(status)}` };
}

/**
 * Copy for a delivered invoice that still has money due.
 */
export function amountDueCopy(invoiceId: number): NotificationCopy {
  return { title: 'مبلغ مستحق', body: `بقي مبلغ الفاتورة ${invoiceId} مستحقاً` };
}

/**
 * Copy for a receipt recorded by the administration.
 */
export function paymentRecordedCopy(amount: string, currency: InvoiceCurrency): NotificationCopy {
  return { title: 'سُجّل دفع', body: `سُجّل إيصال بقيمة ${amount} ${currencyLabel(currency)}` };
}

/**
 * Copy for cash the driver collected on delivery.
 */
export function driverCollectionCopy(amount: string, currency: InvoiceCurrency): NotificationCopy {
  return { title: 'سُجّل دفع', body: `حصّل السائق ${amount} ${currencyLabel(currency)}` };
}

/**
 * Copy for an invoice sent back to the warehouse.
 */
export function invoiceReturnedCopy(invoiceId: number): NotificationCopy {
  return { title: 'عادت الفاتورة للمستودع', body: `عادت الفاتورة ${invoiceId} إلى المستودع` };
}

function invoiceStatusLabel(status: InvoiceStatus): string {
  const labels: Record<InvoiceStatus, string> = {
    [InvoiceStatus.PENDING]: 'قيد المراجعة',
    [InvoiceStatus.APPROVED]: 'موافق عليها',
    [InvoiceStatus.REJECTED]: 'مرفوضة',
    [InvoiceStatus.ASSIGNED]: 'مُسندة',
    [InvoiceStatus.DELIVERED_PAID]: 'مُسلّمة ومدفوعة',
    [InvoiceStatus.DELIVERED_UNPAID]: 'مُسلّمة وغير مدفوعة',
    [InvoiceStatus.NOT_DELIVERED]: 'غير مُسلّمة',
    [InvoiceStatus.RETURNED_TO_WAREHOUSE]: 'عادت للمستودع',
    [InvoiceStatus.OUT_FOR_DELIVERY]: 'خرجت للتوصيل',
  };
  return labels[status];
}

function currencyLabel(currency: InvoiceCurrency): string {
  if (currency === InvoiceCurrency.USD) {
    return 'دولار';
  }
  return 'ل.س';
}
