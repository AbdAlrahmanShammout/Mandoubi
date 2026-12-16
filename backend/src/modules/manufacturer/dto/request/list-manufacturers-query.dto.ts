import { ApiPropertyOptional } from '@nestjs/swagger';
import { IsEnum, IsIn, IsOptional } from 'class-validator';
import { PageQueryDto } from '@/common/paging/page-query.dto';
import { ManufacturerStatus } from '@/modules/manufacturer/enum/manufacturer-status.enum';

const MANUFACTURER_SORT_FIELDS = ['name', 'productCount', 'status'] as const;

/**
 * Manufacturer search. Name and status are applied before paging.
 */
export class ListManufacturersQueryDto extends PageQueryDto {
  @ApiPropertyOptional({ enum: ManufacturerStatus })
  @IsOptional()
  @IsEnum(ManufacturerStatus)
  status?: ManufacturerStatus;
  @ApiPropertyOptional({ enum: MANUFACTURER_SORT_FIELDS })
  @IsOptional()
  @IsIn(MANUFACTURER_SORT_FIELDS)
  sortBy?: (typeof MANUFACTURER_SORT_FIELDS)[number];
  @ApiPropertyOptional({ enum: ['asc', 'desc'] })
  @IsOptional()
  @IsIn(['asc', 'desc'])
  sortDirection?: 'asc' | 'desc';
}
