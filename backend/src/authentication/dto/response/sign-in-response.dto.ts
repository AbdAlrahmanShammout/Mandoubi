import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';

/**
 * Access token returned after a successful sign-in.
 * Mobile sign-in and refresh also return a refresh token.
 */
export class SignInResponseDto {
  @ApiProperty({ example: 'eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOjF9.signature' })
  readonly accessToken: string;
  @ApiPropertyOptional({ example: 'dGhpcy1pcy1hLXJlZnJlc2gtdG9rZW4', description: 'Present for pharmacy and driver sessions.' })
  readonly refreshToken?: string;
  @ApiProperty({ example: 'Bearer' })
  readonly tokenType: 'Bearer';
  @ApiProperty({ example: '15m', description: 'Configured access-token lifetime.' })
  readonly expiresIn: string;
  constructor(accessToken: string, expiresIn: string, refreshToken?: string) {
    this.accessToken = accessToken;
    this.refreshToken = refreshToken;
    this.tokenType = 'Bearer';
    this.expiresIn = expiresIn;
  }
}
