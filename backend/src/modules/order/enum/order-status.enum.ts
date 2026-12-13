/**
 * Parent order state derived from its invoices and whether a driver is assigned. It is not stored.
 */
export enum OrderStatus {
  PENDING = 'PENDING',
  REJECTED = 'REJECTED',
  READY = 'READY',
  ASSIGNED = 'ASSIGNED',
  COMPLETED = 'COMPLETED',
  INCOMPLETE = 'INCOMPLETE',
}
