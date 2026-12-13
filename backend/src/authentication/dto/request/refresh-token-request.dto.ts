import { ApiProperty } from '@nestjs/swagger';
import { Transform } from 'class-transformer';
import { IsString, MaxLength, MinLength } from 'class-validator';

const REFRESH_TOKEN_MIN_LENGTH = 20;
const REFRESH_TOKEN_MAX_LENGTH = 512;

/**
 * Refresh token presented by a mobile client.
 */
export class RefreshTokenRequestDto {
  @ApiProperty({ description: 'Opaque refresh token from the previous sign-in or refresh', minLength: REFRESH_TOKEN_MIN_LENGTH, maxLength: REFRESH_TOKEN_MAX_LENGTH })
  @IsString()
  @MinLength(REFRESH_TOKEN_MIN_LENGTH)
  @MaxLength(REFRESH_TOKEN_MAX_LENGTH)
  @Transform(({ value }: { value: unknown }) => (typeof value === 'string' ? value.trim() : value))
  refreshToken!: string;
}
