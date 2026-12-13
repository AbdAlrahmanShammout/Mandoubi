import { Injectable } from '@nestjs/common';
import { TransactionContext } from '@/common/base/transaction-context';
import { resolvePrismaClient } from '@/providers/database/prisma/prisma-client.resolver';
import { PrismaProviderService } from '@/providers/database/prisma/prisma-provider.service';
import { CreateRefreshTokenRepoInput, RevokeRefreshTokenRepoInput } from '@/modules/refresh-token/defs/refresh-token.defs';
import { RefreshTokenEntity } from '@/modules/refresh-token/entity/refresh-token.entity';
import { RefreshTokenMapper } from '@/modules/refresh-token/mapper/refresh-token.mapper';
import { RefreshTokenRepository } from '@/modules/refresh-token/repository/refresh-token.repository';
import { refreshTokenDetailsInclude } from '@/modules/refresh-token/types/refresh-token-details.include';

/**
 * Prisma storage for hashed mobile refresh tokens.
 */
@Injectable()
export class RefreshTokenPrismaRepository extends RefreshTokenRepository {
  constructor(private readonly prisma: PrismaProviderService) {
    super();
  }
  /** Inserts one hashed token on the given transaction when one is open. */
  async create(input: CreateRefreshTokenRepoInput, context?: TransactionContext): Promise<RefreshTokenEntity> {
    const client = resolvePrismaClient(this.prisma, context);
    const result = await client.refreshToken.create({
      data: {
        userId: input.userId,
        role: input.role,
        sessionId: input.sessionId,
        tokenHash: input.tokenHash,
        expiresAt: input.expiresAt,
      },
      include: refreshTokenDetailsInclude,
    });
    return RefreshTokenMapper.toEntity(result);
  }
  /** Loads one row by its hash, including a revoked row. */
  async findByTokenHash(tokenHash: string, context?: TransactionContext): Promise<RefreshTokenEntity | null> {
    const client = resolvePrismaClient(this.prisma, context);
    const result = await client.refreshToken.findUnique({ where: { tokenHash }, include: refreshTokenDetailsInclude });
    return result ? RefreshTokenMapper.toEntity(result) : null;
  }
  /** Revokes one row only while it is still active. */
  async revokeIfActive(input: RevokeRefreshTokenRepoInput, context?: TransactionContext): Promise<boolean> {
    const client = resolvePrismaClient(this.prisma, context);
    const result = await client.refreshToken.updateMany({
      where: { id: input.id, revokedAt: null },
      data: { revokedAt: new Date(), replacedById: input.replacedById },
    });
    return result.count === 1;
  }
  /** Revokes every active refresh token for the account. */
  async revokeActiveByUserId(userId: number, context?: TransactionContext): Promise<void> {
    const client = resolvePrismaClient(this.prisma, context);
    await client.refreshToken.updateMany({
      where: { userId, revokedAt: null },
      data: { revokedAt: new Date() },
    });
  }
}
