import { createHash, randomBytes } from 'crypto';
import { Injectable } from '@nestjs/common';
import { TransactionContext } from '@/common/base/transaction-context';
import { TransactionRunner } from '@/common/base/transaction-runner';
import { InternalException } from '@/common/exceptions/internal.exception';
import { UnauthenticatedException } from '@/common/exceptions/unauthenticated.exception';
import { JwtConfigService } from '@/config/jwt/jwt-config.service';
import { PharmacySessionService } from '@/modules/pharmacy/pharmacy-session.service';
import { IssueRefreshTokenInput, RotatedRefreshToken, RotateRefreshTokenInput } from '@/modules/refresh-token/defs/refresh-token.defs';
import { RefreshTokenEntity } from '@/modules/refresh-token/entity/refresh-token.entity';
import { RefreshTokenRepository } from '@/modules/refresh-token/repository/refresh-token.repository';
import { AccountRole } from '@/modules/user/enum/account-role.enum';
import { AccountStatus } from '@/modules/user/enum/account-status.enum';
import { UserEntity } from '@/modules/user/entity/user.entity';
import { UserService } from '@/modules/user/user.service';

const LIFETIME_PATTERN = /^(\d+)(s|m|h|d)$/;
const SECONDS_BY_UNIT = { s: 1, m: 60, h: 3600, d: 86400 } as const;
const REFRESH_TOKEN_BYTES = 32;

interface InsertedRefreshToken {
  readonly refreshToken: string;
  readonly id: number;
}

/**
 * A revoked refresh token was presented again. The caller revokes the remaining family.
 */
class RefreshTokenReuseException extends Error {
  readonly userId: number;
  constructor(userId: number) {
    super('A revoked refresh token was presented again');
    this.userId = userId;
  }
}

/**
 * Issues, rotates, and revokes opaque mobile refresh tokens.
 */
@Injectable()
export class RefreshTokenService {
  constructor(
    private readonly refreshTokenRepository: RefreshTokenRepository,
    private readonly transactionRunner: TransactionRunner,
    private readonly userService: UserService,
    private readonly pharmacySessionService: PharmacySessionService,
    private readonly jwtConfig: JwtConfigService,
  ) {}
  /**
   * Stores a new refresh token and returns the raw secret once.
   */
  async issue(input: IssueRefreshTokenInput): Promise<string> {
    return this.transactionRunner.run(async (context) => {
      const inserted = await this.insertToken(input, context);
      return inserted.refreshToken;
    });
  }
  /**
   * Revokes the account's active refresh tokens, then issues one replacement.
   */
  async replaceForUser(input: IssueRefreshTokenInput): Promise<string> {
    return this.transactionRunner.run(async (context) => {
      await this.refreshTokenRepository.revokeActiveByUserId(input.userId, context);
      const inserted = await this.insertToken(input, context);
      return inserted.refreshToken;
    });
  }
  /**
   * Exchanges a live refresh token for a new one. Reuse of a revoked token ends the family.
   */
  async rotate(input: RotateRefreshTokenInput): Promise<RotatedRefreshToken> {
    try {
      return await this.transactionRunner.run((context) => this.rotateInTransaction(input, context));
    } catch (error) {
      if (error instanceof RefreshTokenReuseException) {
        await this.refreshTokenRepository.revokeActiveByUserId(error.userId);
        throw new UnauthenticatedException();
      }
      throw error;
    }
  }
  /**
   * Revokes one presented token when it belongs to the expected role.
   */
  async revokePresented(input: RotateRefreshTokenInput): Promise<void> {
    const current = await this.refreshTokenRepository.findByTokenHash(hashToken(input.refreshToken));
    if (!current || current.role !== input.role || current.revokedAt !== null) {
      return;
    }
    await this.refreshTokenRepository.revokeIfActive({ id: current.id, replacedById: null });
  }
  /**
   * Revokes every active refresh token for the account.
   */
  async revokeActiveByUserId(userId: number): Promise<void> {
    await this.refreshTokenRepository.revokeActiveByUserId(userId);
  }
  private async rotateInTransaction(input: RotateRefreshTokenInput, context: TransactionContext): Promise<RotatedRefreshToken> {
    const current = this.assertCurrentToken(await this.refreshTokenRepository.findByTokenHash(hashToken(input.refreshToken), context), input.role);
    await this.assertAccount(current, input.role);
    const inserted = await this.insertToken({ userId: current.userId, role: current.role, sessionId: current.sessionId ?? undefined }, context);
    const revoked = await this.refreshTokenRepository.revokeIfActive({ id: current.id, replacedById: inserted.id }, context);
    if (!revoked) {
      throw new UnauthenticatedException();
    }
    return { refreshToken: inserted.refreshToken, userId: current.userId, role: current.role, sessionId: current.sessionId };
  }
  private assertCurrentToken(current: RefreshTokenEntity | null, role: AccountRole): RefreshTokenEntity {
    if (!current) {
      throw new UnauthenticatedException();
    }
    if (current.revokedAt !== null) {
      if (current.replacedById !== null) {
        throw new RefreshTokenReuseException(current.userId);
      }
      throw new UnauthenticatedException();
    }
    if (current.expiresAt.getTime() <= Date.now() || current.role !== role) {
      throw new UnauthenticatedException();
    }
    if (role === AccountRole.DRIVER && current.sessionId !== null) {
      throw new UnauthenticatedException();
    }
    return current;
  }
  private async assertAccount(current: RefreshTokenEntity, role: AccountRole): Promise<void> {
    const user = await this.userService.findUserById(current.userId);
    if (!user || user.status !== AccountStatus.ACTIVE || user.role !== role) {
      throw new UnauthenticatedException();
    }
    if (role === AccountRole.PHARMACY) {
      await this.assertPharmacySession(user, current.sessionId);
    }
  }
  private async assertPharmacySession(user: UserEntity, sessionId: number | null): Promise<void> {
    if (user.pharmacyId === null || sessionId === null) {
      throw new UnauthenticatedException();
    }
    await this.pharmacySessionService.assertActiveSession({ sessionId, pharmacyId: user.pharmacyId });
  }
  private async insertToken(input: IssueRefreshTokenInput, context: TransactionContext): Promise<InsertedRefreshToken> {
    const refreshToken = randomBytes(REFRESH_TOKEN_BYTES).toString('base64url');
    const created = await this.refreshTokenRepository.create({
      userId: input.userId,
      role: input.role,
      sessionId: input.sessionId ?? null,
      tokenHash: hashToken(refreshToken),
      expiresAt: new Date(Date.now() + this.readLifetimeSeconds() * 1000),
    }, context);
    return { refreshToken, id: created.id };
  }
  private readLifetimeSeconds(): number {
    const match = LIFETIME_PATTERN.exec(this.jwtConfig.refreshExpiresIn);
    if (!match) {
      throw new InternalException('The refresh-token lifetime is invalid');
    }
    const amount = Number(match[1]);
    const unit = match[2] as keyof typeof SECONDS_BY_UNIT;
    return amount * SECONDS_BY_UNIT[unit];
  }
}

function hashToken(token: string): string {
  return createHash('sha256').update(token).digest('hex');
}
