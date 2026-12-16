import { AccountRole } from '@/modules/user/enum/account-role.enum';
import { AccountStatus } from '@/modules/user/enum/account-status.enum';

/**
 * Row written when a credential is created.
 */
export interface CreateUserRepoInput {
  readonly role: AccountRole;
  readonly mobileNumber: string;
  readonly passwordHash: string;
  readonly status: AccountStatus;
  readonly pharmacyId: number | null;
  readonly driverId: number | null;
}

/**
 * Status written onto one administrator credential.
 */
export interface UpdateUserStatusByIdRepoInput {
  readonly id: number;
  readonly status: AccountStatus;
}

/**
 * Status change addressed by the linked pharmacy.
 */
export interface UpdateUserStatusByPharmacyRepoInput {
  readonly pharmacyId: number;
  readonly status: AccountStatus;
}

/**
 * Status change addressed by the linked driver.
 */
export interface UpdateUserStatusByDriverRepoInput {
  readonly driverId: number;
  readonly status: AccountStatus;
}

/**
 * Sign-in fields written onto the credential linked to a driver.
 */
export interface UpdateUserSignInByDriverRepoInput {
  readonly driverId: number;
  readonly mobileNumber: string;
  readonly passwordHash?: string;
  readonly endSessions: boolean;
}

/**
 * Sign-in fields written onto the credential linked to a pharmacy.
 */
export interface UpdateUserSignInByPharmacyRepoInput {
  readonly pharmacyId: number;
  readonly mobileNumber: string;
  readonly passwordHash?: string;
  readonly endSessions: boolean;
}
