import { InvoiceStatus } from '@/modules/invoice/enum/invoice-status.enum';
import { OrderStatus } from '@/modules/order/enum/order-status.enum';

const AWAITING_RESULT: readonly InvoiceStatus[] = [InvoiceStatus.APPROVED, InvoiceStatus.ASSIGNED, InvoiceStatus.OUT_FOR_DELIVERY];
const UNFINISHED_DELIVERY: readonly InvoiceStatus[] = [InvoiceStatus.NOT_DELIVERED, InvoiceStatus.RETURNED_TO_WAREHOUSE];
const DELIVERED: readonly InvoiceStatus[] = [InvoiceStatus.DELIVERED_PAID, InvoiceStatus.DELIVERED_UNPAID];

/**
 * Calculates the parent order state. A driver can be assigned only when every invoice is approved or rejected.
 */
export function deriveOrderStatus(statuses: readonly InvoiceStatus[], hasAssignment: boolean): OrderStatus {
  if (statuses.length === 0 || statuses.some((status) => status === InvoiceStatus.PENDING)) {
    return OrderStatus.PENDING;
  }
  if (statuses.every((status) => status === InvoiceStatus.REJECTED)) {
    return OrderStatus.REJECTED;
  }
  const deliverable = statuses.filter((status) => status !== InvoiceStatus.REJECTED);
  if (deliverable.some((status) => AWAITING_RESULT.includes(status))) {
    return hasAssignment ? OrderStatus.ASSIGNED : OrderStatus.READY;
  }
  if (deliverable.some((status) => UNFINISHED_DELIVERY.includes(status))) {
    return OrderStatus.INCOMPLETE;
  }
  if (deliverable.every((status) => DELIVERED.includes(status))) {
    return OrderStatus.COMPLETED;
  }
  return OrderStatus.PENDING;
}
