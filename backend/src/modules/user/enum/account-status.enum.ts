/**
 * Whether an account may sign in. Pending and rejected apply to pharmacy applications.
 */
export enum AccountStatus {
  ACTIVE = 'ACTIVE',
  DISABLED = 'DISABLED',
  PENDING = 'PENDING',
  REJECTED = 'REJECTED',
}
