import { ApiPropertyOptional } from '@nestjs/swagger';
import { IsIn, IsOptional } from 'class-validator';
import { PageQueryDto } from '@/common/paging/page-query.dto';

const WAREHOUSE_SORT_FIELDS = ['name', 'address', 'productCount'] as const;

/**
 * Warehouse search. Name is applied before paging, and one column can set the order.
 */
export class ListWarehousesQueryDto extends PageQueryDto {
  @ApiPropertyOptional({ enum: WAREHOUSE_SORT_FIELDS })
  @IsOptional()
  @IsIn(WAREHOUSE_SORT_FIELDS)
  sortBy?: (typeof WAREHOUSE_SORT_FIELDS)[number];
  @ApiPropertyOptional({ enum: ['asc', 'desc'] })
  @IsOptional()
  @IsIn(['asc', 'desc'])
  sortDirection?: 'asc' | 'desc';
}
