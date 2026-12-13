import { DeliveryAssignmentEntity } from '@/modules/delivery/entity/delivery-assignment.entity';
import { InvoiceEntity } from '@/modules/invoice/entity/invoice.entity';
import { InvoiceStatus } from '@/modules/invoice/enum/invoice-status.enum';

/**
 * One invoice of an order assignment, shaped the way a driver task expects it.
 */
export function assignmentTask(assignment: DeliveryAssignmentEntity, invoice: InvoiceEntity): DeliveryAssignmentEntity {
  const task = new DeliveryAssignmentEntity({
    id: assignment.id,
    orderId: assignment.orderId,
    driverId: assignment.driverId,
    assignedByUserId: assignment.assignedByUserId,
    createdAt: assignment.createdAt,
    updatedAt: assignment.updatedAt,
  });
  task.invoice = invoice;
  task.pharmacy = assignment.pharmacy;
  task.invoices = assignment.invoices;
  return task;
}

/**
 * Keeps the invoices whose status is one of the requested values.
 */
export function tasksForStatuses(assignment: DeliveryAssignmentEntity, statuses: readonly InvoiceStatus[]): DeliveryAssignmentEntity[] {
  return (assignment.invoices ?? []).filter((invoice) => statuses.includes(invoice.status)).map((invoice) => assignmentTask(assignment, invoice));
}
