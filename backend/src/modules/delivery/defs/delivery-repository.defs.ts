import { ResolvedDeliveryResult } from '@/modules/delivery/helpers/resolve-delivery-result.helper';

/**
 * Order assigned to one driver by an administrator.
 */
export interface CreateDeliveryAssignmentRepoInput {
  readonly orderId: number;
  readonly driverId: number;
  readonly assignedByUserId: number;
}

/**
 * One assigned order and the moment it counts as that driver's trip.
 */
export interface DriverTripSource {
  readonly orderId: number;
  readonly occurredAt: Date;
}

/**
 * Append-only delivery result.
 */
export interface CreateDeliveryEventRepoInput extends ResolvedDeliveryResult {
  readonly assignmentId: number;
  readonly invoiceId: number;
  readonly driverId: number;
  readonly occurredAt: Date;
}
