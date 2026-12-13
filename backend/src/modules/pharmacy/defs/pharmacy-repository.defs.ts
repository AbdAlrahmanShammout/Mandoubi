import { AccountStatus } from '@/modules/user/enum/account-status.enum';

/**
 * Row written for a pharmacy profile.
 */
export interface CreatePharmacyRepoInput {
  readonly name: string;
  readonly licenseHolderName: string;
  readonly mobileNumber: string;
  readonly governorateId: number;
  readonly areaId: number;
  readonly addressDetail: string;
  readonly status: AccountStatus;
}

/**
 * Status change addressed by pharmacy id.
 */
export interface UpdatePharmacyStatusRepoInput {
  readonly id: number;
  readonly status: AccountStatus;
}

/**
 * Approval or rejection stored with the profile.
 */
export interface ReviewPharmacyRepoInput {
  readonly id: number;
  readonly status: AccountStatus;
  readonly rejectionReason: string | null;
}
