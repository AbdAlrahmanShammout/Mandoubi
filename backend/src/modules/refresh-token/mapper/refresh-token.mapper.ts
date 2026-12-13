import { AccountRole } from '@/modules/user/enum/account-role.enum';
import { RefreshTokenEntity } from '@/modules/refresh-token/entity/refresh-token.entity';
import { RefreshTokenType } from '@/modules/refresh-token/types/refresh-token-details-schema.type';

/**
 * Maps a refresh-token row to the domain entity.
 */
export class RefreshTokenMapper {
  /**
   * Copies the persistence payload into a refresh-token entity.
   */
  static toEntity(payload: RefreshTokenType): RefreshTokenEntity {
    return new RefreshTokenEntity({
      id: payload.id,
      userId: payload.userId,
      role: payload.role as AccountRole,
      sessionId: payload.sessionId,
      tokenHash: payload.tokenHash,
      expiresAt: payload.expiresAt,
      revokedAt: payload.revokedAt,
      replacedById: payload.replacedById,
      createdAt: payload.createdAt,
      updatedAt: payload.updatedAt,
      deletedAt: null,
    });
  }
}
