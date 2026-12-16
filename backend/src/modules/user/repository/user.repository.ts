import { TransactionContext } from '@/common/base/transaction-context';
import { CreateUserRepoInput, UpdateUserSignInByDriverRepoInput, UpdateUserSignInByPharmacyRepoInput, UpdateUserStatusByDriverRepoInput, UpdateUserStatusByIdRepoInput, UpdateUserStatusByPharmacyRepoInput } from '@/modules/user/defs/user-repository.defs';
import { AccountRole } from '@/modules/user/enum/account-role.enum';
import { UserEntity } from '@/modules/user/entity/user.entity';

/**
 * Persistence contract for credential accounts.
 */
export abstract class UserRepository {
  /**
   * Inserts one credential.
   */
  abstract create(input: CreateUserRepoInput, context?: TransactionContext): Promise<UserEntity>;
  /**
   * Loads one credential by id, or null when it is missing.
   */
  abstract findById(id: number): Promise<UserEntity | null>;
  /**
   * Loads one credential by mobile number, or null when it is missing.
   */
  abstract findByMobileNumber(mobileNumber: string): Promise<UserEntity | null>;
  /**
   * Lists credentials of one role that have not been deleted, oldest id first.
   */
  abstract listByRole(role: AccountRole): Promise<UserEntity[]>;
  /**
   * Counts credentials of one role that can still sign in.
   */
  abstract countActiveByRole(role: AccountRole): Promise<number>;
  /**
   * Changes one administrator's status. Returns null when that admin does not exist.
   */
  abstract updateStatusById(input: UpdateUserStatusByIdRepoInput, context?: TransactionContext): Promise<UserEntity | null>;
  /**
   * Updates the credential linked to a pharmacy. Returns false when none exists.
   */
  abstract updateStatusByPharmacyId(input: UpdateUserStatusByPharmacyRepoInput, context?: TransactionContext): Promise<boolean>;
  /**
   * Updates the credential linked to a driver. Returns false when none exists.
   */
  abstract updateStatusByDriverId(input: UpdateUserStatusByDriverRepoInput, context?: TransactionContext): Promise<boolean>;
  /**
   * Replaces the driver sign-in. Returns false when the credential is missing.
   */
  abstract updateSignInByDriverId(input: UpdateUserSignInByDriverRepoInput, context?: TransactionContext): Promise<boolean>;
  /**
   * Replaces the pharmacy sign-in. Returns false when the credential is missing.
   */
  abstract updateSignInByPharmacyId(input: UpdateUserSignInByPharmacyRepoInput, context?: TransactionContext): Promise<boolean>;
}
