import { Injectable } from '@nestjs/common';
import { TransactionContext } from '@/common/base/transaction-context';
import { TransactionRunner } from '@/common/base/transaction-runner';
import { ConflictException } from '@/common/exceptions/conflict.exception';
import { InternalException } from '@/common/exceptions/internal.exception';
import { InvalidStateException } from '@/common/exceptions/invalid-state.exception';
import { ResourceNotFoundException } from '@/common/exceptions/resource-not-found.exception';
import { DriverTripSource } from '@/modules/delivery/defs/delivery-repository.defs';
import { DeliveryAssignmentEntity } from '@/modules/delivery/entity/delivery-assignment.entity';
import { DeliveryEventEntity } from '@/modules/delivery/entity/delivery-event.entity';
import { DeliveryResult } from '@/modules/delivery/enum/delivery-result.enum';
import { assignmentTask, tasksForStatuses } from '@/modules/delivery/helpers/assignment-task.helper';
import { isRepeatedDeliveryResult } from '@/modules/delivery/helpers/is-repeated-delivery-result.helper';
import { DeliveryResultSelection, ResolvedDeliveryResult, resolveDeliveryResult } from '@/modules/delivery/helpers/resolve-delivery-result.helper';
import { DeliveryRepository } from '@/modules/delivery/repository/delivery.repository';
import { DriverService } from '@/modules/driver/driver.service';
import { InvoiceEntity } from '@/modules/invoice/entity/invoice.entity';
import { InvoiceItemEntity } from '@/modules/invoice/entity/invoice-item.entity';
import { InvoiceStatus } from '@/modules/invoice/enum/invoice-status.enum';
import { InvoiceService } from '@/modules/invoice/invoice.service';
import { AuditAction } from '@/modules/audit/enum/audit-action.enum';
import { AuditService } from '@/modules/audit/audit.service';
import { NotificationAudience } from '@/modules/notification/enum/notification-audience.enum';
import { NotificationKind } from '@/modules/notification/enum/notification-kind.enum';
import { amountDueCopy, deliveryUpdatedCopy, invoiceAssignedCopy } from '@/modules/notification/helpers/notification-copy';
import { NotificationService } from '@/modules/notification/notification.service';
import { OrderStatus } from '@/modules/order/enum/order-status.enum';
import { deriveOrderStatus } from '@/modules/order/helpers/derive-order-status.helper';
import { OrderService } from '@/modules/order/order.service';
import { PaymentService } from '@/modules/payment/payment.service';
import { ProductService } from '@/modules/product/product.service';
import { AccountStatus } from '@/modules/user/enum/account-status.enum';

const OPEN_INVOICE_STATUSES: readonly InvoiceStatus[] = [InvoiceStatus.APPROVED, InvoiceStatus.ASSIGNED, InvoiceStatus.OUT_FOR_DELIVERY];
const COUNTED_INVOICE_STATUSES: readonly InvoiceStatus[] = [
  InvoiceStatus.APPROVED,
  InvoiceStatus.ASSIGNED,
  InvoiceStatus.OUT_FOR_DELIVERY,
  InvoiceStatus.DELIVERED_PAID,
  InvoiceStatus.DELIVERED_UNPAID,
  InvoiceStatus.NOT_DELIVERED,
  InvoiceStatus.RETURNED_TO_WAREHOUSE,
];

/**
 * Order an administrator gives to one driver.
 */
interface AssignDeliveryInput {
  readonly orderId: number;
  readonly driverId: number;
  readonly assignedByUserId: number;
}

/**
 * Result recorded by the assigned driver for one invoice of the order.
 */
interface RecordDeliveryInput extends DeliveryResultSelection {
  readonly invoiceId: number;
  readonly driverId: number;
  readonly actorUserId: number;
}

/**
 * Stored event plus the invoice status it produced.
 */
export interface RecordedDelivery {
  readonly event: DeliveryEventEntity;
  readonly invoiceStatus: InvoiceStatus;
}

/**
 * Assigns an order to one driver and stores one delivery result per approved invoice.
 */
@Injectable()
export class DeliveryService {
  constructor(
    private readonly deliveryRepository: DeliveryRepository,
    private readonly invoiceService: InvoiceService,
    private readonly orderService: OrderService,
    private readonly driverService: DriverService,
    private readonly productService: ProductService,
    private readonly paymentService: PaymentService,
    private readonly auditService: AuditService,
    private readonly notificationService: NotificationService,
    private readonly transactionRunner: TransactionRunner,
  ) {}
  /**
   * Assigns one ready order, or sends an incomplete order out again, to an active driver.
   */
  async assignOrder(input: AssignDeliveryInput): Promise<DeliveryAssignmentEntity> {
    const driver = await this.driverService.getDriverById(input.driverId);
    if (driver.status !== AccountStatus.ACTIVE) {
      throw new InvalidStateException({ message: 'The driver account is not active', code: 'DRIVER_INACTIVE' });
    }
    const order = await this.orderService.getOrderById(input.orderId);
    const invoices = requireInvoices(order.invoices);
    const status = deriveOrderStatus(invoices.map((invoice) => invoice.status), order.hasAssignment);
    if (status === OrderStatus.READY) {
      return this.assignReadyOrder(input);
    }
    if (status === OrderStatus.INCOMPLETE) {
      return this.reopenIncompleteOrder(input, invoices);
    }
    if (status === OrderStatus.ASSIGNED) {
      throw new ConflictException({ message: 'This order already has a driver', code: 'ORDER_ALREADY_ASSIGNED' });
    }
    throw new InvalidStateException({ message: 'A driver can be assigned only after every invoice is approved or rejected, and at least one is approved', code: 'ORDER_NOT_READY' });
  }
  /**
   * Lists the approved invoices still waiting for this driver's result.
   */
  async listOpenForDriver(driverId: number): Promise<DeliveryAssignmentEntity[]> {
    const assignments = await this.deliveryRepository.listOpenByDriverId(driverId);
    return assignments.flatMap((assignment) => tasksForStatuses(assignment, OPEN_INVOICE_STATUSES));
  }
  /**
   * Lists each order assigned to the driver, timed by its latest delivery.
   */
  async listTripsForDriver(driverId: number): Promise<DriverTripSource[]> {
    return this.deliveryRepository.listTripsByDriverId(driverId);
  }
  /**
   * Lists every non-rejected invoice on orders assigned to one driver.
   */
  async listForDriver(driverId: number): Promise<DeliveryAssignmentEntity[]> {
    const assignments = await this.deliveryRepository.listByDriverId(driverId);
    return assignments.flatMap((assignment) => tasksForStatuses(assignment, COUNTED_INVOICE_STATUSES));
  }
  /**
   * Records one result. A delivered invoice issues its reserved quantity without reducing available stock again.
   */
  async recordResult(input: RecordDeliveryInput): Promise<RecordedDelivery> {
    const resolved = resolveDeliveryResult(input);
    const driver = await this.driverService.getDriverById(input.driverId);
    return this.transactionRunner.run(async (context) => {
      const current = await this.invoiceService.getInvoiceInTransaction(input.invoiceId, context);
      const assignment = await this.deliveryRepository.findByOrderId(current.orderId, context);
      if (!assignment || assignment.driverId !== input.driverId) {
        throw new ResourceNotFoundException('Delivery assignment', input.invoiceId);
      }
      const latestEvent = await this.deliveryRepository.findLatestEventByInvoiceId(input.invoiceId, context);
      if (isRepeatedDeliveryResult({ invoiceStatus: current.status, recordedResult: latestEvent?.result ?? null, submittedResult: resolved.result }) && latestEvent) {
        return { event: latestEvent, invoiceStatus: current.status };
      }
      const previousStatus = current.status;
      const invoice = await this.invoiceService.markDelivered(input.invoiceId, invoiceStatusFor(resolved.result), context);
      const event = await this.deliveryRepository.appendEvent({
        assignmentId: assignment.id,
        invoiceId: input.invoiceId,
        driverId: input.driverId,
        occurredAt: new Date(),
        ...resolved,
      }, context);
      await this.issueDeliveredStock(invoice, resolved, context);
      await this.recordCollection(assignment, driver.name, invoice, resolved, event.occurredAt, input.actorUserId, context);
      await this.recordStatus(input.actorUserId, input.invoiceId, previousStatus, invoice.status, context);
      await this.notifyDelivery(input.invoiceId, assignment.pharmacy?.id, invoice.status, context);
      return { event, invoiceStatus: invoice.status };
    });
  }
  private async assignReadyOrder(input: AssignDeliveryInput): Promise<DeliveryAssignmentEntity> {
    return this.transactionRunner.run(async (context) => {
      const assignment = await this.deliveryRepository.createAssignment(input, context);
      const approved = (assignment.invoices ?? []).filter((invoice) => invoice.status === InvoiceStatus.APPROVED);
      const first = approved[0];
      if (!first) {
        throw new InternalException('The ready order has no approved invoice');
      }
      for (const invoice of approved) {
        await this.notifyAssigned(invoice.id, input.driverId, assignment.pharmacy?.id, context);
      }
      return assignmentTask(assignment, first);
    });
  }
  private async reopenIncompleteOrder(input: AssignDeliveryInput, invoices: readonly InvoiceEntity[]): Promise<DeliveryAssignmentEntity> {
    return this.transactionRunner.run(async (context) => {
      const updated = await this.deliveryRepository.reassign(input, context);
      if (!updated) {
        throw new ResourceNotFoundException('Delivery assignment', input.orderId);
      }
      for (const invoice of invoices) {
        await this.reopenInvoice(input, invoice, context);
      }
      const assignment = await this.deliveryRepository.findByOrderId(input.orderId, context);
      if (!assignment) {
        throw new ResourceNotFoundException('Delivery assignment', input.orderId);
      }
      const open = (assignment.invoices ?? []).filter((invoice) => invoice.status === InvoiceStatus.APPROVED);
      const first = open[0];
      if (!first) {
        throw new InternalException('The incomplete order has no invoice to send again');
      }
      for (const invoice of open) {
        await this.notifyAssigned(invoice.id, input.driverId, assignment.pharmacy?.id, context);
      }
      return assignmentTask(assignment, first);
    });
  }
  private async reopenInvoice(input: AssignDeliveryInput, invoice: InvoiceEntity, context: TransactionContext): Promise<void> {
    if (invoice.status !== InvoiceStatus.NOT_DELIVERED && invoice.status !== InvoiceStatus.RETURNED_TO_WAREHOUSE) {
      return;
    }
    const reopened = await this.invoiceService.reopenForDelivery(invoice.id, context);
    if (invoice.status === InvoiceStatus.RETURNED_TO_WAREHOUSE) {
      await this.reserveItems(requireItems(reopened), context);
    }
    await this.recordStatus(input.assignedByUserId, invoice.id, invoice.status, InvoiceStatus.APPROVED, context);
  }
  private async issueDeliveredStock(invoice: InvoiceEntity, resolved: ResolvedDeliveryResult, context: TransactionContext): Promise<void> {
    if (resolved.result === DeliveryResult.NOT_DELIVERED) {
      return;
    }
    for (const item of requireItems(invoice)) {
      await this.productService.issueRecordedStock({ productId: item.productId, warehouseId: item.primaryWarehouseId, quantity: item.totalQuantity }, context);
    }
  }
  private async reserveItems(items: readonly InvoiceItemEntity[], context: TransactionContext): Promise<void> {
    for (const item of items) {
      await this.productService.reserveRecordedStock({ productId: item.productId, warehouseId: item.primaryWarehouseId, quantity: item.totalQuantity }, context);
    }
  }
  private async recordCollection(assignment: DeliveryAssignmentEntity, driverName: string, invoice: InvoiceEntity, resolved: ResolvedDeliveryResult, occurredAt: Date, actorUserId: number, context: TransactionContext): Promise<void> {
    if (resolved.result !== DeliveryResult.DELIVERED_PAID) {
      return;
    }
    if (!assignment.pharmacy) {
      throw new InternalException('The pharmacy to visit was not loaded');
    }
    await this.paymentService.recordDriverCollection({
      pharmacyId: assignment.pharmacy.id,
      driverId: assignment.driverId,
      driverName,
      invoice,
      occurredAt,
      actorUserId,
    }, context);
  }
  private async recordStatus(actorUserId: number, invoiceId: number, from: InvoiceStatus, to: InvoiceStatus, context: TransactionContext): Promise<void> {
    await this.auditService.record({
      actorUserId,
      action: AuditAction.INVOICE_STATUS_CHANGED,
      resourceType: 'invoice',
      resourceId: String(invoiceId),
      detail: { from, to },
    }, context);
  }
  private async notifyAssigned(invoiceId: number, driverId: number, pharmacyId: number | undefined, context: TransactionContext): Promise<void> {
    const assignedCopy = invoiceAssignedCopy(invoiceId);
    const message = { kind: NotificationKind.INVOICE_ASSIGNED, title: assignedCopy.title, body: assignedCopy.body, resourceType: 'invoice', resourceId: invoiceId };
    await this.notificationService.notify({ ...message, audience: NotificationAudience.DRIVER, audienceId: driverId }, context);
    if (pharmacyId !== undefined) {
      await this.notificationService.notify({ ...message, audience: NotificationAudience.PHARMACY, audienceId: pharmacyId }, context);
    }
  }
  private async notifyDelivery(invoiceId: number, pharmacyId: number | undefined, status: InvoiceStatus, context: TransactionContext): Promise<void> {
    const updatedCopy = deliveryUpdatedCopy(invoiceId, status);
    const message = { title: updatedCopy.title, body: updatedCopy.body, resourceType: 'invoice', resourceId: invoiceId };
    await this.notificationService.notify({ ...message, audience: NotificationAudience.ADMIN, audienceId: null, kind: NotificationKind.DELIVERY_UPDATED }, context);
    if (pharmacyId === undefined) {
      return;
    }
    await this.notificationService.notify({ ...message, audience: NotificationAudience.PHARMACY, audienceId: pharmacyId, kind: NotificationKind.DELIVERY_UPDATED }, context);
    if (status === InvoiceStatus.DELIVERED_UNPAID) {
      const dueCopy = amountDueCopy(invoiceId);
      await this.notificationService.notify({ ...message, audience: NotificationAudience.PHARMACY, audienceId: pharmacyId, kind: NotificationKind.AMOUNT_DUE, title: dueCopy.title, body: dueCopy.body }, context);
    }
  }
}

function invoiceStatusFor(result: DeliveryResult): InvoiceStatus {
  if (result === DeliveryResult.DELIVERED_PAID) {
    return InvoiceStatus.DELIVERED_PAID;
  }
  if (result === DeliveryResult.DELIVERED_UNPAID) {
    return InvoiceStatus.DELIVERED_UNPAID;
  }
  return InvoiceStatus.NOT_DELIVERED;
}

function requireInvoices(invoices: InvoiceEntity[] | undefined): readonly InvoiceEntity[] {
  if (!invoices) {
    throw new InternalException('The order invoices were not loaded');
  }
  return invoices;
}

function requireItems(invoice: InvoiceEntity): readonly InvoiceItemEntity[] {
  if (!invoice.items) {
    throw new InvalidStateException({ message: 'The invoice lines were not loaded', code: 'INVOICE_LINES_MISSING' });
  }
  return invoice.items;
}
