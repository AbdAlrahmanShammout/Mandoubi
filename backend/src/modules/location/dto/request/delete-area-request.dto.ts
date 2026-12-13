import { ApiPropertyOptional } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import { IsInt, IsOptional, Min } from 'class-validator';

/**
 * Optional replacement required when pharmacies still use the area.
 */
export class DeleteAreaRequestDto {
  @ApiPropertyOptional({ description: 'Area that receives the pharmacies', example: 4 })
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  replacementAreaId?: number;
}
