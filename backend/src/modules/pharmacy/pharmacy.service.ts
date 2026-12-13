import { Injectable } from '@nestjs/common';
import { TransactionContext } from '@/common/base/transaction-context';
import { TransactionRunner } from '@/common/base/transaction-runner';
import { ConflictException } from '@/common/exceptions/conflict.exception';
import { InvalidStateException } from '@/common/exceptions/invalid-state.exception';
import { ResourceNotFoundException } from '@/common/exceptions/resource-not-found.exception';
import { Page, normalizePage } from '@/common/paging/page';
import { AreaService } from '@/modules/location/area.service';
import { CreatePharmacyAccountServiceInput, ReviewPharmacyAccountServiceInput, UpdatePharmacyProfileServiceInput, UpdatePharmacyStatusServiceInput } from '@/modules/pharmacy/defs/pharmacy-service.defs';
import { PharmacyEntity } from '@/modules/pharmacy/entity/pharmacy.entity';
import { buildPharmacyAccountActivity, PharmacyAccountActivity } from '@/modules/pharmacy/helpers/build-pharmacy-account-activity.helper';
import { PharmacyRepository, PharmacySearchInput } from '@/modules/pharmacy/repository/pharmacy.repository';
import { PharmacySessionRepository } from '@/modules/pharmacy/repository/pharmacy-session.repository';
import { AccountRole } from '@/modules/user/enum/account-role.enum';
import { AccountStatus } from '@/modules/user/enum/account-status.enum';
import { UserService } from '@/modules/user/user.service';

const OPERATIONAL_STATUSES = [AccountStatus.ACTIVE, AccountStatus.DISABLED] as const;

/**
 * Pharmacy profiles and the credential created with each one.
 */
@Injectable()
export class PharmacyService {
  constructor(
    private readonly pharmacyRepository: PharmacyRepository,
    private readonly pharmacySessionRepository: PharmacySessionRepository,
    private readonly areaService: AreaService,
    private readonly userService: UserService,
    private readonly transactionRunner: TransactionRunner,
  ) {}
  /**
   * Opens a pharmacy profile and its sign-in credential together.
   */
  async createAccount(input: CreatePharmacyAccountServiceInput): Promise<PharmacyEntity> {
    await this.assertMobileAvailable(input.mobileNumber);
    await this.assertAreaBelongsToGovernorate(input.areaId, input.governorateId);
    const passwordHash = await this.userService.createPasswordHash(input.password);
    return this.transactionRunner.run(async (context) => {
      const pharmacy = await this.pharmacyRepository.create({
        name: input.name,
        licenseHolderName: input.licenseHolderName,
        mobileNumber: input.mobileNumber,
        governorateId: input.governorateId,
        areaId: input.areaId,
        addressDetail: input.addressDetail,
        status: input.status,
      }, context);
      await this.userService.createCredential({
        role: AccountRole.PHARMACY,
        mobileNumber: input.mobileNumber,
        passwordHash,
        pharmacyId: pharmacy.id,
        status: input.status,
      }, context);
      return pharmacy;
    });
  }
  /**
   * Loads one pharmacy or fails when it does not exist.
   */
  async getPharmacyById(id: number): Promise<PharmacyEntity> {
    const pharmacy = await this.pharmacyRepository.findById(id);
    if (!pharmacy) {
      throw new ResourceNotFoundException('Pharmacy', id);
    }
    return pharmacy;
  }
  /**
   * Searches pharmacies by name, holder, mobile, address, or id, then returns one page.
   */
  async searchPharmacies(input: Omit<PharmacySearchInput, 'limit' | 'offset'> & { readonly limit?: number; readonly offset?: number }): Promise<Page<PharmacyEntity>> {
    const page = normalizePage(input.limit, input.offset);
    const result = await this.pharmacyRepository.search({ ...input, ...page });
    return { ...result, ...page };
  }
  /**
   * Order counts and both-currency balances for the pharmacies on one page.
   */
  async summarizeAccounts(pharmacyIds: readonly number[]): Promise<ReadonlyMap<number, PharmacyAccountActivity>> {
    const sources = await this.pharmacyRepository.listAccountSources(pharmacyIds);
    return buildPharmacyAccountActivity({ pharmacyIds, ...sources });
  }
  /**
   * Enables or disables a pharmacy that has already been approved.
   */
  async updateAccountStatus(input: UpdatePharmacyStatusServiceInput): Promise<PharmacyEntity> {
    const current = await this.getPharmacyById(input.pharmacyId);
    this.assertOperationalChange(current.status, input.status);
    return this.transactionRunner.run(async (context) => {
      const pharmacy = await this.pharmacyRepository.updateStatus({ id: input.pharmacyId, status: input.status }, context);
      if (!pharmacy) {
        throw new ResourceNotFoundException('Pharmacy', input.pharmacyId);
      }
      await this.userService.updateStatusByPharmacyId({ pharmacyId: input.pharmacyId, status: input.status }, context);
      return pharmacy;
    });
  }
  /**
   * Replaces the pharmacy profile and the sign-in that belongs to it.
   */
  async updateProfile(input: UpdatePharmacyProfileServiceInput): Promise<PharmacyEntity> {
    const current = await this.getPharmacyById(input.pharmacyId);
    await this.assertAreaBelongsToGovernorate(input.areaId, input.governorateId);
    const mobileChanged = current.mobileNumber !== input.mobileNumber;
    if (mobileChanged) {
      await this.assertMobileAvailable(input.mobileNumber);
    }
    const passwordHash = input.password === undefined ? undefined : await this.userService.createPasswordHash(input.password);
    const endSessions = mobileChanged || input.password !== undefined;
    return this.transactionRunner.run(async (context) => this.saveProfile(input, passwordHash, endSessions, context));
  }
  /**
   * Approves or rejects a pending pharmacy application.
   */
  async reviewAccount(input: ReviewPharmacyAccountServiceInput): Promise<PharmacyEntity> {
    const current = await this.getPharmacyById(input.pharmacyId);
    if (current.status !== AccountStatus.PENDING) {
      throw new InvalidStateException({
        message: 'Only a pending pharmacy can be approved or rejected',
        code: 'PHARMACY_NOT_PENDING',
      });
    }
    const approved = input.decision === 'APPROVE';
    const reason = input.reason?.trim() ?? '';
    if (!approved && reason.length < 2) {
      throw new InvalidStateException({
        message: 'A rejection needs a reason',
        code: 'REJECTION_REASON_REQUIRED',
      });
    }
    const status = approved ? AccountStatus.ACTIVE : AccountStatus.REJECTED;
    return this.transactionRunner.run(async (context) => {
      const pharmacy = await this.pharmacyRepository.applyReview({
        id: input.pharmacyId,
        status,
        rejectionReason: approved ? null : reason,
      }, context);
      if (!pharmacy) {
        throw new ResourceNotFoundException('Pharmacy', input.pharmacyId);
      }
      await this.userService.updateStatusByPharmacyId({ pharmacyId: input.pharmacyId, status }, context);
      return pharmacy;
    });
  }
  private async saveProfile(
    input: UpdatePharmacyProfileServiceInput,
    passwordHash: string | undefined,
    endSessions: boolean,
    context: TransactionContext,
  ): Promise<PharmacyEntity> {
    const pharmacy = await this.pharmacyRepository.updateProfile({
      id: input.pharmacyId,
      name: input.name,
      licenseHolderName: input.licenseHolderName,
      mobileNumber: input.mobileNumber,
      governorateId: input.governorateId,
      areaId: input.areaId,
      addressDetail: input.addressDetail,
    }, context);
    if (!pharmacy) {
      throw new ResourceNotFoundException('Pharmacy', input.pharmacyId);
    }
    await this.userService.updatePharmacySignIn({
      pharmacyId: input.pharmacyId,
      mobileNumber: input.mobileNumber,
      passwordHash,
      endSessions,
    }, context);
    if (endSessions) {
      await this.pharmacySessionRepository.revokeActiveByPharmacyId(input.pharmacyId, context);
    }
    return pharmacy;
  }
  private async assertMobileAvailable(mobileNumber: string): Promise<void> {
    const pharmacy = await this.pharmacyRepository.findByMobileNumber(mobileNumber);
    const user = await this.userService.findUserByMobileNumber(mobileNumber);
    if (pharmacy || user) {
      throw new ConflictException({
        message: 'An account with this mobile number already exists',
        code: 'MOBILE_NUMBER_IN_USE',
      });
    }
  }
  private async assertAreaBelongsToGovernorate(areaId: number, governorateId: number): Promise<void> {
    const area = await this.areaService.getAreaById(areaId);
    if (area.governorateId !== governorateId) {
      throw new InvalidStateException({
        message: 'The area does not belong to the selected governorate',
        code: 'AREA_GOVERNORATE_MISMATCH',
      });
    }
  }
  private assertOperationalChange(current: AccountStatus, next: AccountStatus): void {
    const currentIsOperational = OPERATIONAL_STATUSES.some((status) => status === current);
    const nextIsOperational = OPERATIONAL_STATUSES.some((status) => status === next);
    if (!currentIsOperational || !nextIsOperational) {
      throw new InvalidStateException({
        message: 'Approve or reject this pharmacy before changing its access',
        code: 'PHARMACY_REVIEW_REQUIRED',
      });
    }
  }
}
