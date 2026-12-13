import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { Transform, Type } from 'class-transformer';
import { IsInt, IsOptional, IsString, Matches, MaxLength, Min, MinLength } from 'class-validator';
import { MOBILE_NUMBER_PATTERN } from '@/common/constants/mobile-number.constant';
import { PASSWORD_MAX_LENGTH, PASSWORD_MIN_LENGTH } from '@/common/constants/password.constant';

/**
 * Pharmacy profile fields an administrator can replace. Password is optional.
 */
export class UpdatePharmacyProfileRequestDto {
  @ApiProperty({ description: 'Pharmacy display name', example: 'صيدلية الشفاء' })
  @IsString()
  @MinLength(2)
  @MaxLength(120)
  @Transform(({ value }: { value: unknown }) => (typeof value === 'string' ? value.trim() : value))
  name!: string;
  @ApiProperty({ description: 'Name of the license holder', example: 'أحمد علي' })
  @IsString()
  @MinLength(2)
  @MaxLength(120)
  @Transform(({ value }: { value: unknown }) => (typeof value === 'string' ? value.trim() : value))
  licenseHolderName!: string;
  @ApiProperty({ description: 'Pharmacy sign-in mobile number', example: '0999123456' })
  @IsString()
  @Matches(MOBILE_NUMBER_PATTERN)
  @Transform(({ value }: { value: unknown }) => (typeof value === 'string' ? value.trim() : value))
  mobileNumber!: string;
  @ApiProperty({ description: 'Governorate id', example: 1 })
  @Type(() => Number)
  @IsInt()
  @Min(1)
  governorateId!: number;
  @ApiProperty({ description: 'Area id inside the governorate', example: 11 })
  @Type(() => Number)
  @IsInt()
  @Min(1)
  areaId!: number;
  @ApiProperty({ description: 'Street and building detail', example: 'بناء الشام، طابق ٢، شارع بغداد' })
  @IsString()
  @MinLength(2)
  @MaxLength(500)
  @Transform(({ value }: { value: unknown }) => (typeof value === 'string' ? value.trim() : value))
  addressDetail!: string;
  @ApiPropertyOptional({ description: 'Replacement sign-in password. Omit to keep the current password.', minLength: PASSWORD_MIN_LENGTH, maxLength: PASSWORD_MAX_LENGTH })
  @IsOptional()
  @IsString()
  @MinLength(PASSWORD_MIN_LENGTH)
  @MaxLength(PASSWORD_MAX_LENGTH)
  password?: string;
}
