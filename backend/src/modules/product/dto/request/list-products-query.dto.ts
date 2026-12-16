import { ApiPropertyOptional } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import { IsEnum, IsIn, IsInt, IsOptional, Max, Min } from 'class-validator';
import { PageQueryDto } from '@/common/paging/page-query.dto';
import { ProductAvailability } from '@/modules/product/enum/product-availability.enum';
import { ProductCategory } from '@/modules/product/enum/product-category.enum';
import { ProductStatus } from '@/modules/product/enum/product-status.enum';

const PRODUCT_SORT_FIELDS = ['name', 'barcode', 'manufacturer', 'category', 'availability', 'status', 'pharmacyPrice', 'warehouse', 'availableQuantity', 'offer'] as const;
const OFFER_FILTERS = ['ACTIVE', 'NONE'] as const;
const MAX_AVAILABLE_ABOVE = 1_000_000_000;

/**
 * Product search. Text, category, availability, and status are applied before paging.
 */
export class ListProductsQueryDto extends PageQueryDto {
  @ApiPropertyOptional({ enum: ProductCategory })
  @IsOptional()
  @IsEnum(ProductCategory)
  category?: ProductCategory;
  @ApiPropertyOptional({ enum: ProductAvailability })
  @IsOptional()
  @IsEnum(ProductAvailability)
  availability?: ProductAvailability;
  @ApiPropertyOptional({ enum: ProductStatus })
  @IsOptional()
  @IsEnum(ProductStatus)
  status?: ProductStatus;
  @ApiPropertyOptional({ description: 'Keeps products of one manufacturer.', example: 4 })
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  manufacturerId?: number;
  @ApiPropertyOptional({ description: 'Keeps products whose primary warehouse is this one.', example: 1 })
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  primaryWarehouseId?: number;
  @ApiPropertyOptional({ description: 'Keeps products whose available primary-warehouse quantity is greater than this number.', example: 5 })
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(0)
  @Max(MAX_AVAILABLE_ABOVE)
  availableAbove?: number;
  @ApiPropertyOptional({ enum: OFFER_FILTERS, description: 'ACTIVE keeps products on offer. NONE keeps products without an offer.' })
  @IsOptional()
  @IsIn(OFFER_FILTERS)
  offer?: (typeof OFFER_FILTERS)[number];
  @ApiPropertyOptional({ enum: PRODUCT_SORT_FIELDS })
  @IsOptional()
  @IsIn(PRODUCT_SORT_FIELDS)
  sortBy?: (typeof PRODUCT_SORT_FIELDS)[number];
  @ApiPropertyOptional({ enum: ['asc', 'desc'] })
  @IsOptional()
  @IsIn(['asc', 'desc'])
  sortDirection?: 'asc' | 'desc';
}
