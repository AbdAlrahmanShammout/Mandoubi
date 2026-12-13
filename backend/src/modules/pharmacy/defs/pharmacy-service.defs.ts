import { AccountStatus } from '@/modules/user/enum/account-status.enum';

/**
 * Profile and password used when a pharmacy account is opened.
 */
export interface CreatePharmacyAccountServiceInput {
  readonly name: string;
  readonly licenseHolderName: string;
  readonly mobileNumber: string;
  readonly governorateId: number;
  readonly areaId: number;
  readonly addressDetail: string;
  readonly password: string;
  readonly status: AccountStatus;
}

/**
 * Status change for one pharmacy and its credential.
 */
export interface UpdatePharmacyStatusServiceInput {
  readonly pharmacyId: number;
  readonly status: AccountStatus;
}

/**
 * Profile fields an administrator can replace. Password is omitted to keep the current one.
 */
export interface UpdatePharmacyProfileServiceInput {
  readonly pharmacyId: number;
  readonly name: string;
  readonly licenseHolderName: string;
  readonly mobileNumber: string;
  readonly governorateId: number;
  readonly areaId: number;
  readonly addressDetail: string;
  readonly password?: string;
}

/**
 * Administrator decision on a pending pharmacy application.
 */
export interface ReviewPharmacyAccountServiceInput {
  readonly pharmacyId: number;
  readonly decision: 'APPROVE' | 'REJECT';
  readonly reason?: string;
}
