import { AccountRole } from '@/modules/user/enum/account-role.enum';

/**
 * Values required to store one new refresh token.
 */
export interface IssueRefreshTokenInput {
  readonly userId: number;
  readonly role: AccountRole;
  readonly sessionId?: number;
}

/**
 * Refresh token a mobile client wants to exchange.
 */
export interface RotateRefreshTokenInput {
  readonly refreshToken: string;
  readonly role: AccountRole;
}

/**
 * New refresh token and the account it belongs to.
 */
export interface RotatedRefreshToken {
  readonly refreshToken: string;
  readonly userId: number;
  readonly role: AccountRole;
  readonly sessionId: number | null;
}

/**
 * Row written for one refresh token. The raw token is never stored.
 */
export interface CreateRefreshTokenRepoInput {
  readonly userId: number;
  readonly role: AccountRole;
  readonly sessionId: number | null;
  readonly tokenHash: string;
  readonly expiresAt: Date;
}

/**
 * Active row that should become unusable.
 */
export interface RevokeRefreshTokenRepoInput {
  readonly id: number;
  readonly replacedById: number | null;
}
