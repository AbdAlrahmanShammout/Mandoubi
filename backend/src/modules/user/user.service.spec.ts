import { describe, expect, it } from '@jest/globals';
import { TransactionContext } from '@/common/base/transaction-context';
import { ConflictException } from '@/common/exceptions/conflict.exception';
import { InvalidStateException } from '@/common/exceptions/invalid-state.exception';
import { AdminConfigService } from '@/config/admin/admin-config.service';
import { CreateUserRepoInput, UpdateUserSignInByDriverRepoInput, UpdateUserSignInByPharmacyRepoInput, UpdateUserStatusByDriverRepoInput, UpdateUserStatusByIdRepoInput, UpdateUserStatusByPharmacyRepoInput } from '@/modules/user/defs/user-repository.defs';
import { UserEntity } from '@/modules/user/entity/user.entity';
import { AccountRole } from '@/modules/user/enum/account-role.enum';
import { AccountStatus } from '@/modules/user/enum/account-status.enum';
import { UserRepository } from '@/modules/user/repository/user.repository';
import { UserService } from '@/modules/user/user.service';

const FIRST_ADMIN_ID = 1;
const SECOND_ADMIN_ID = 2;

class MemoryUserRepository extends UserRepository {
  readonly rows: UserEntity[] = [];
  private nextId = 1;
  async create(input: CreateUserRepoInput): Promise<UserEntity> {
    const now = new Date();
    const entity = new UserEntity({
      id: this.nextId,
      role: input.role,
      mobileNumber: input.mobileNumber,
      passwordHash: input.passwordHash,
      status: input.status,
      pharmacyId: input.pharmacyId,
      driverId: input.driverId,
      createdAt: now,
      updatedAt: now,
      deletedAt: null,
    });
    this.nextId += 1;
    this.rows.push(entity);
    return entity;
  }
  async findById(id: number): Promise<UserEntity | null> {
    return this.rows.find((row) => row.id === id && row.deletedAt === null) ?? null;
  }
  async findByMobileNumber(mobileNumber: string): Promise<UserEntity | null> {
    return this.rows.find((row) => row.mobileNumber === mobileNumber && row.deletedAt === null) ?? null;
  }
  async listByRole(role: AccountRole): Promise<UserEntity[]> {
    return this.rows.filter((row) => row.role === role && row.deletedAt === null);
  }
  async countActiveByRole(role: AccountRole): Promise<number> {
    return this.rows.filter((row) => row.role === role && row.status === AccountStatus.ACTIVE && row.deletedAt === null).length;
  }
  async updateStatusById(input: UpdateUserStatusByIdRepoInput): Promise<UserEntity | null> {
    const row = this.rows.find((candidate) => candidate.id === input.id && candidate.role === AccountRole.ADMIN && candidate.deletedAt === null);
    if (!row) {
      return null;
    }
    row.status = input.status;
    return row;
  }
  async updateStatusByPharmacyId(_input: UpdateUserStatusByPharmacyRepoInput, _context?: TransactionContext): Promise<boolean> {
    return false;
  }
  async updateStatusByDriverId(_input: UpdateUserStatusByDriverRepoInput, _context?: TransactionContext): Promise<boolean> {
    return false;
  }
  async updateSignInByDriverId(_input: UpdateUserSignInByDriverRepoInput, _context?: TransactionContext): Promise<boolean> {
    return false;
  }
  async updateSignInByPharmacyId(_input: UpdateUserSignInByPharmacyRepoInput, _context?: TransactionContext): Promise<boolean> {
    return false;
  }
}

function createService(repository: MemoryUserRepository): UserService {
  return new UserService(repository, { mobileNumber: '0999000000', password: 'password-123' } as AdminConfigService);
}

function seedAdmin(repository: MemoryUserRepository, id: number, mobileNumber: string): void {
  const now = new Date();
  repository.rows.push(new UserEntity({
    id,
    role: AccountRole.ADMIN,
    mobileNumber,
    passwordHash: 'hash',
    status: AccountStatus.ACTIVE,
    pharmacyId: null,
    driverId: null,
    createdAt: now,
    updatedAt: now,
    deletedAt: null,
  }));
}

describe('UserService administrator accounts', () => {
  it('creates an administrator that is not linked to a pharmacy or a driver', async () => {
    const repository = new MemoryUserRepository();
    const created = await createService(repository).createAdmin({ mobileNumber: '0999111222', password: 'password-123' });
    expect(created.role).toBe(AccountRole.ADMIN);
    expect(created.pharmacyId).toBeNull();
    expect(created.driverId).toBeNull();
    expect(created.passwordHash.startsWith('scrypt:')).toBe(true);
    expect(created.passwordHash).not.toContain('password-123');
  });
  it('rejects a mobile number that already belongs to an account', async () => {
    const repository = new MemoryUserRepository();
    seedAdmin(repository, FIRST_ADMIN_ID, '0999111222');
    await expect(createService(repository).createAdmin({ mobileNumber: '0999111222', password: 'password-123' })).rejects.toBeInstanceOf(ConflictException);
  });
  it('lists only administrator accounts', async () => {
    const repository = new MemoryUserRepository();
    seedAdmin(repository, FIRST_ADMIN_ID, '0999000000');
    const now = new Date();
    repository.rows.push(new UserEntity({
      id: 9,
      role: AccountRole.DRIVER,
      mobileNumber: '0999222333',
      passwordHash: 'hash',
      status: AccountStatus.ACTIVE,
      pharmacyId: null,
      driverId: 4,
      createdAt: now,
      updatedAt: now,
      deletedAt: null,
    }));
    const admins = await createService(repository).listAdmins();
    expect(admins.map((admin) => admin.id)).toEqual([FIRST_ADMIN_ID]);
  });
  it('refuses to disable the signed-in administrator', async () => {
    const repository = new MemoryUserRepository();
    seedAdmin(repository, FIRST_ADMIN_ID, '0999000000');
    seedAdmin(repository, SECOND_ADMIN_ID, '0999111222');
    await expect(createService(repository).updateAdminStatus({
      adminId: FIRST_ADMIN_ID,
      actorId: FIRST_ADMIN_ID,
      status: AccountStatus.DISABLED,
    })).rejects.toBeInstanceOf(InvalidStateException);
  });
  it('refuses to disable the last active administrator', async () => {
    const repository = new MemoryUserRepository();
    seedAdmin(repository, FIRST_ADMIN_ID, '0999000000');
    await expect(createService(repository).updateAdminStatus({
      adminId: FIRST_ADMIN_ID,
      actorId: SECOND_ADMIN_ID,
      status: AccountStatus.DISABLED,
    })).rejects.toBeInstanceOf(InvalidStateException);
  });
  it('disables another administrator while one active account remains', async () => {
    const repository = new MemoryUserRepository();
    seedAdmin(repository, FIRST_ADMIN_ID, '0999000000');
    seedAdmin(repository, SECOND_ADMIN_ID, '0999111222');
    const updated = await createService(repository).updateAdminStatus({
      adminId: SECOND_ADMIN_ID,
      actorId: FIRST_ADMIN_ID,
      status: AccountStatus.DISABLED,
    });
    expect(updated.status).toBe(AccountStatus.DISABLED);
  });
});
