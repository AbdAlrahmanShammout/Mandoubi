/**
 * Pharmacy whose server session and refresh tokens are being closed.
 */
export interface SignOutPharmacyInput {
  readonly userId: number;
  readonly pharmacyId: number;
}
