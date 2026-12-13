import { TransactionContext } from '@/common/base/transaction-context';
import { CreateDeliveryAssignmentRepoInput, CreateDeliveryEventRepoInput, DriverTripSource } from '@/modules/delivery/defs/delivery-repository.defs';
import { DeliveryAssignmentEntity } from '@/modules/delivery/entity/delivery-assignment.entity';
import { DeliveryEventEntity } from '@/modules/delivery/entity/delivery-event.entity';

/**
 * Persistence contract for order assignments and append-only delivery events.
 */
export abstract class DeliveryRepository {
  /** Inserts the assignment for one order. */
  abstract createAssignment(input: CreateDeliveryAssignmentRepoInput, context?: TransactionContext): Promise<DeliveryAssignmentEntity>;
  /** Loads the assignment of one order, or null when it has not been assigned. */
  abstract findByOrderId(orderId: number, context?: TransactionContext): Promise<DeliveryAssignmentEntity | null>;
  /** Lists orders still waiting for this driver's result. */
  abstract listOpenByDriverId(driverId: number): Promise<DeliveryAssignmentEntity[]>;
  /** Lists every order assigned to one driver. */
  abstract listByDriverId(driverId: number): Promise<DeliveryAssignmentEntity[]>;
  /** Lists each assigned order with the time of its latest delivery, or the assignment time. */
  abstract listTripsByDriverId(driverId: number): Promise<DriverTripSource[]>;
  /** Points an existing order assignment at another driver. Returns false when the order has no assignment. */
  abstract reassign(input: { readonly orderId: number; readonly driverId: number; readonly assignedByUserId: number }, context: TransactionContext): Promise<boolean>;
  /** Inserts one delivery result. Existing rows stay unchanged. */
  abstract appendEvent(input: CreateDeliveryEventRepoInput, context?: TransactionContext): Promise<DeliveryEventEntity>;
  /** Loads the newest result stored for one invoice. */
  abstract findLatestEventByInvoiceId(invoiceId: number, context?: TransactionContext): Promise<DeliveryEventEntity | null>;
}
