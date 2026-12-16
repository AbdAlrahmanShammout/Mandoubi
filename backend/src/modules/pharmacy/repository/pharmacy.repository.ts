import { TransactionContext } from '@/common/base/transaction-context';
import { CreatePharmacyRepoInput, ReviewPharmacyRepoInput, UpdatePharmacyProfileRepoInput, UpdatePharmacyStatusRepoInput } from '@/modules/pharmacy/defs/pharmacy-repository.defs';
import { PharmacyEntity } from '@/modules/pharmacy/entity/pharmacy.entity';
import { PharmacyLedgerFilter } from '@/modules/pharmacy/enum/pharmacy-ledger-filter.enum';
import { PharmacyMoneySource, PharmacyOrderSource } from '@/modules/pharmacy/helpers/build-pharmacy-account-activity.helper';
import { AccountStatus } from '@/modules/user/enum/account-status.enum';

/**
 * Orders and money rows for one page of pharmacy account cards.
 */
export interface PharmacyAccountSources {
  readonly orders: readonly PharmacyOrderSource[];
  readonly charges: readonly PharmacyMoneySource[];
  readonly payments: readonly PharmacyMoneySource[];
}

export interface PharmacySearchInput {
  readonly search?: string;
  readonly status?: AccountStatus;
  readonly ledger?: PharmacyLedgerFilter;
  readonly sortBy?: 'name' | 'address' | 'mobileNumber' | 'status';
  readonly sortDirection?: 'asc' | 'desc';
  readonly limit: number;
  readonly offset: number;
}

/**
 * Persistence contract for pharmacy profiles.
 */
export abstract class PharmacyRepository {
  /** Inserts one pharmacy profile. */
  abstract create(input: CreatePharmacyRepoInput, context?: TransactionContext): Promise<PharmacyEntity>;
  /** Loads one pharmacy by id, or null when it is missing. */
  abstract findById(id: number): Promise<PharmacyEntity | null>;
  /** Loads one pharmacy by mobile number, or null when it is missing. */
  abstract findByMobileNumber(mobileNumber: string): Promise<PharmacyEntity | null>;
  /** Returns one page of pharmacies matching name, mobile, address, or id, plus the full match count. */
  abstract search(input: PharmacySearchInput): Promise<{ readonly items: readonly PharmacyEntity[]; readonly total: number }>;
  /** Loads the orders and money used to summarise the given pharmacy accounts. */
  abstract listAccountSources(pharmacyIds: readonly number[]): Promise<PharmacyAccountSources>;
  /** Updates status and returns the pharmacy, or null when it is missing. */
  abstract updateStatus(input: UpdatePharmacyStatusRepoInput, context?: TransactionContext): Promise<PharmacyEntity | null>;
  /** Stores an approval or rejection and returns the pharmacy, or null when it is missing. */
  abstract applyReview(input: ReviewPharmacyRepoInput, context?: TransactionContext): Promise<PharmacyEntity | null>;
  /** Replaces the profile and returns the pharmacy, or null when it is missing. */
  abstract updateProfile(input: UpdatePharmacyProfileRepoInput, context?: TransactionContext): Promise<PharmacyEntity | null>;
}
