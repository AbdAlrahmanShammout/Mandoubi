import type { NotificationKind } from '@/api/api-types';

const KIND_LABELS: Record<NotificationKind, string> = {
  ORDER_SUBMITTED: 'طلب جديد',
  INVOICE_APPROVED: 'موافقة على فاتورة',
  INVOICE_REJECTED: 'رفض فاتورة',
  INVOICE_ASSIGNED: 'إسناد فاتورة',
  DELIVERY_UPDATED: 'تحديث التوصيل',
  PAYMENT_RECORDED: 'تسجيل دفع',
  AMOUNT_DUE: 'مبلغ مستحق',
};

/**
 * Arabic label for a notification kind.
 */
export function notificationKindLabel(kind: NotificationKind): string {
  return KIND_LABELS[kind];
}

/**
 * Kind filter options, with an all-values row first.
 */
export function notificationKindOptions(): readonly (readonly [string, string])[] {
  return [
    ['ALL', 'كل الأنواع'],
    ...Object.entries(KIND_LABELS),
  ];
}
