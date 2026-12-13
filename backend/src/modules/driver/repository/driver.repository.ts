import { TransactionContext } from '@/common/base/transaction-context';
import { CreateDriverRepoInput, UpdateDriverProfileRepoInput, UpdateDriverStatusRepoInput } from '@/modules/driver/defs/driver-repository.defs';
import { DriverEntity } from '@/modules/driver/entity/driver.entity';
import { DriverLedgerFilter } from '@/modules/driver/enum/driver-ledger-filter.enum';
import { AccountStatus } from '@/modules/user/enum/account-status.enum';

/**
 * Driver search applied before the page is cut.
 */
export interface DriverSearchInput {
  readonly search?: string;
  readonly status?: AccountStatus;
  readonly ledger?: DriverLedgerFilter;
  readonly limit: number;
  readonly offset: number;
}

/**
 * Persistence contract for driver profiles.
 */
export abstract class DriverRepository {
  /** Inserts one driver profile. */
  abstract create(input: CreateDriverRepoInput, context?: TransactionContext): Promise<DriverEntity>;
  /** Loads one driver by id, or null when it is missing. */
  abstract findById(id: number): Promise<DriverEntity | null>;
  /** Loads one driver by mobile number, or null when it is missing. */
  abstract findByMobileNumber(mobileNumber: string): Promise<DriverEntity | null>;
  /** Returns one page of drivers matching name, mobile, or id, plus the full match count. */
  abstract search(input: DriverSearchInput): Promise<{ readonly items: readonly DriverEntity[]; readonly total: number }>;
  /** Updates status and returns the driver, or null when it is missing. */
  abstract updateStatus(input: UpdateDriverStatusRepoInput, context?: TransactionContext): Promise<DriverEntity | null>;
  /** Replaces the profile and returns the driver, or null when it is missing. */
  abstract updateProfile(input: UpdateDriverProfileRepoInput, context?: TransactionContext): Promise<DriverEntity | null>;
}
