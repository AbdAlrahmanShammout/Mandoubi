import { describe, expect, it } from '@jest/globals';
import { TransactionContext } from '@/common/base/transaction-context';
import { TransactionRunner } from '@/common/base/transaction-runner';
import { UnauthenticatedException } from '@/common/exceptions/unauthenticated.exception';
import { JwtConfigService } from '@/config/jwt/jwt-config.service';
import { AssertActivePharmacySessionInput } from '@/modules/pharmacy/defs/pharmacy-session.defs';
import { PharmacySessionService } from '@/modules/pharmacy/pharmacy-session.service';
import { CreateRefreshTokenRepoInput, RevokeRefreshTokenRepoInput } from '@/modules/refresh-token/defs/refresh-token.defs';
import { RefreshTokenEntity } from '@/modules/refresh-token/entity/refresh-token.entity';
import { RefreshTokenRepository } from '@/modules/refresh-token/repository/refresh-token.repository';
import { RefreshTokenService } from '@/modules/refresh-token/refresh-token.service';
import { AccountRole } from '@/modules/user/enum/account-role.enum';
import { AccountStatus } from '@/modules/user/enum/account-status.enum';
import { UserEntity } from '@/modules/user/entity/user.entity';
import { UserService } from '@/modules/user/user.service';

const PHARMACY_ID = 9;
const SESSION_ID = 3;
const USER_ID = 4;

class MemoryRefreshTokenRepository extends RefreshTokenRepository {
  readonly rows: RefreshTokenEntity[] = [];
  private nextId = 1;
  async create(input: CreateRefreshTokenRepoInput): Promise<RefreshTokenEntity> {
    const now = new Date();
    const entity = new RefreshTokenEntity({
      id: this.nextId,
      userId: input.userId,
      role: input.role,
      sessionId: input.sessionId,
      tokenHash: input.tokenHash,
      expiresAt: input.expiresAt,
      revokedAt: null,
      replacedById: null,
      createdAt: now,
      updatedAt: now,
      deletedAt: null,
    });
    this.nextId += 1;
    this.rows.push(entity);
    return entity;
  }
  async findByTokenHash(tokenHash: string): Promise<RefreshTokenEntity | null> {
    return this.rows.find((row) => row.tokenHash === tokenHash) ?? null;
  }
  async revokeIfActive(input: RevokeRefreshTokenRepoInput): Promise<boolean> {
    const row = this.rows.find((candidate) => candidate.id === input.id && candidate.revokedAt === null);
    if (!row) {
      return false;
    }
    row.revokedAt = new Date();
    row.replacedById = input.replacedById;
    return true;
  }
  async revokeActiveByUserId(userId: number): Promise<void> {
    const revokedAt = new Date();
    this.rows.filter((row) => row.userId === userId && row.revokedAt === null).forEach((row) => {
      row.revokedAt = revokedAt;
    });
  }
}

class UnusedTransactionContext extends TransactionContext {}

class ImmediateTransactionRunner extends TransactionRunner {
  async run<T>(work: (context: TransactionContext) => Promise<T>): Promise<T> {
    return work(new UnusedTransactionContext());
  }
}

function createPharmacyUser(status: AccountStatus = AccountStatus.ACTIVE): UserEntity {
  const now = new Date();
  return new UserEntity({
    id: USER_ID,
    role: AccountRole.PHARMACY,
    mobileNumber: '0999000001',
    passwordHash: 'hash',
    status,
    pharmacyId: PHARMACY_ID,
    driverId: null,
    createdAt: now,
    updatedAt: now,
    deletedAt: null,
  });
}

function createService(repository: MemoryRefreshTokenRepository, user: UserEntity, activeSessions: Set<number>): RefreshTokenService {
  const userService = {
    findUserById: (id: number): Promise<UserEntity | null> => Promise.resolve(user.id === id ? user : null),
  } as unknown as UserService;
  const pharmacySessionService = {
    assertActiveSession: (input: AssertActivePharmacySessionInput): Promise<void> => {
      if (!activeSessions.has(input.sessionId) || input.pharmacyId !== PHARMACY_ID) {
        return Promise.reject(new UnauthenticatedException());
      }
      return Promise.resolve();
    },
  } as unknown as PharmacySessionService;
  const jwtConfig = { refreshExpiresIn: '30d' } as JwtConfigService;
  return new RefreshTokenService(repository, new ImmediateTransactionRunner(), userService, pharmacySessionService, jwtConfig);
}

describe('RefreshTokenService', () => {
  it('stores a hash and rotates the raw token once', async () => {
    const repository = new MemoryRefreshTokenRepository();
    const service = createService(repository, createPharmacyUser(), new Set([SESSION_ID]));
    const first = await service.issue({ userId: USER_ID, role: AccountRole.PHARMACY, sessionId: SESSION_ID });
    const rotated = await service.rotate({ refreshToken: first, role: AccountRole.PHARMACY });
    expect(repository.rows[0]?.tokenHash).not.toBe(first);
    expect(repository.rows[0]?.tokenHash).toHaveLength(64);
    expect(rotated.refreshToken).not.toBe(first);
    expect(rotated.sessionId).toBe(SESSION_ID);
    await expect(service.rotate({ refreshToken: rotated.refreshToken, role: AccountRole.PHARMACY })).resolves.toEqual(expect.objectContaining({ userId: USER_ID }));
  });
  it('revokes the replacement when a rotated token is presented again', async () => {
    const repository = new MemoryRefreshTokenRepository();
    const service = createService(repository, createPharmacyUser(), new Set([SESSION_ID]));
    const first = await service.issue({ userId: USER_ID, role: AccountRole.PHARMACY, sessionId: SESSION_ID });
    const rotated = await service.rotate({ refreshToken: first, role: AccountRole.PHARMACY });
    await expect(service.rotate({ refreshToken: first, role: AccountRole.PHARMACY })).rejects.toBeInstanceOf(UnauthenticatedException);
    await expect(service.rotate({ refreshToken: rotated.refreshToken, role: AccountRole.PHARMACY })).rejects.toBeInstanceOf(UnauthenticatedException);
  });
  it('rejects a token revoked by a newer sign-in without ending the new session', async () => {
    const repository = new MemoryRefreshTokenRepository();
    const service = createService(repository, createPharmacyUser(), new Set([SESSION_ID, SESSION_ID + 1]));
    const first = await service.issue({ userId: USER_ID, role: AccountRole.PHARMACY, sessionId: SESSION_ID });
    const replacement = await service.replaceForUser({ userId: USER_ID, role: AccountRole.PHARMACY, sessionId: SESSION_ID + 1 });
    await expect(service.rotate({ refreshToken: first, role: AccountRole.PHARMACY })).rejects.toBeInstanceOf(UnauthenticatedException);
    await expect(service.rotate({ refreshToken: replacement, role: AccountRole.PHARMACY })).resolves.toEqual(expect.objectContaining({ sessionId: SESSION_ID + 1 }));
  });
  it('rejects an unknown token, the wrong role, a closed session, and a disabled account', async () => {
    const repository = new MemoryRefreshTokenRepository();
    const activeSessions = new Set([SESSION_ID]);
    const service = createService(repository, createPharmacyUser(), activeSessions);
    const token = await service.issue({ userId: USER_ID, role: AccountRole.PHARMACY, sessionId: SESSION_ID });
    await expect(service.rotate({ refreshToken: 'missing-refresh-token-value', role: AccountRole.PHARMACY })).rejects.toBeInstanceOf(UnauthenticatedException);
    await expect(service.rotate({ refreshToken: token, role: AccountRole.DRIVER })).rejects.toBeInstanceOf(UnauthenticatedException);
    activeSessions.delete(SESSION_ID);
    await expect(service.rotate({ refreshToken: token, role: AccountRole.PHARMACY })).rejects.toBeInstanceOf(UnauthenticatedException);
    activeSessions.add(SESSION_ID);
    const disabled = createService(repository, createPharmacyUser(AccountStatus.DISABLED), activeSessions);
    await expect(disabled.rotate({ refreshToken: token, role: AccountRole.PHARMACY })).rejects.toBeInstanceOf(UnauthenticatedException);
  });
  it('keeps a second driver device signed in', async () => {
    const repository = new MemoryRefreshTokenRepository();
    const driver = createPharmacyUser();
    driver.role = AccountRole.DRIVER;
    driver.pharmacyId = null;
    driver.driverId = 8;
    const service = createService(repository, driver, new Set());
    const first = await service.issue({ userId: USER_ID, role: AccountRole.DRIVER });
    const second = await service.issue({ userId: USER_ID, role: AccountRole.DRIVER });
    await expect(service.rotate({ refreshToken: first, role: AccountRole.DRIVER })).resolves.toEqual(expect.objectContaining({ sessionId: null }));
    await expect(service.rotate({ refreshToken: second, role: AccountRole.DRIVER })).resolves.toEqual(expect.objectContaining({ sessionId: null }));
  });
  it('rotates an administrator refresh token', async () => {
    const repository = new MemoryRefreshTokenRepository();
    const admin = createPharmacyUser();
    admin.role = AccountRole.ADMIN;
    admin.pharmacyId = null;
    const service = createService(repository, admin, new Set());
    const refreshToken = await service.issue({ userId: USER_ID, role: AccountRole.ADMIN });
    const rotated = await service.rotate({ refreshToken, role: AccountRole.ADMIN });
    expect(rotated.sessionId).toBeNull();
    await service.revokePresented({ refreshToken: rotated.refreshToken, role: AccountRole.ADMIN });
    await expect(service.rotate({ refreshToken: rotated.refreshToken, role: AccountRole.ADMIN })).rejects.toBeInstanceOf(UnauthenticatedException);
  });
});
