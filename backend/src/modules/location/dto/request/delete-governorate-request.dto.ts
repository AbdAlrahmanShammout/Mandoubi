import { ApiPropertyOptional } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import { IsInt, IsOptional, Min } from 'class-validator';

/**
 * Optional replacement required when pharmacies still use the governorate.
 */
export class DeleteGovernorateRequestDto {
  @ApiPropertyOptional({ description: 'Governorate that receives the pharmacies', example: 2 })
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  replacementGovernorateId?: number;
  @ApiPropertyOptional({ description: 'Area inside the replacement governorate', example: 4 })
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  replacementAreaId?: number;
}
