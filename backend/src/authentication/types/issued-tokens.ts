/**
 * Access token and the refresh token that can mint the next one.
 */
export interface IssuedTokens {
  readonly accessToken: string;
  readonly refreshToken: string;
}
