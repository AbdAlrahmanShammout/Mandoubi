import { TransactionContext } from '@/common/base/transaction-context';
import { CreateRefreshTokenRepoInput, RevokeRefreshTokenRepoInput } from '@/modules/refresh-token/defs/refresh-token.defs';
import { RefreshTokenEntity } from '@/modules/refresh-token/entity/refresh-token.entity';

/**
 * Persistence contract for mobile refresh tokens.
 */
export abstract class RefreshTokenRepository {
  /** Inserts one hashed refresh token. */
  abstract create(input: CreateRefreshTokenRepoInput, context?: TransactionContext): Promise<RefreshTokenEntity>;
  /** Loads the row for a token hash, including a revoked row. */
  abstract findByTokenHash(tokenHash: string, context?: TransactionContext): Promise<RefreshTokenEntity | null>;
  /** Marks one active row revoked. Returns false when another request already did. */
  abstract revokeIfActive(input: RevokeRefreshTokenRepoInput, context?: TransactionContext): Promise<boolean>;
  /** Marks every active row for the account revoked. */
  abstract revokeActiveByUserId(userId: number, context?: TransactionContext): Promise<void>;
}
