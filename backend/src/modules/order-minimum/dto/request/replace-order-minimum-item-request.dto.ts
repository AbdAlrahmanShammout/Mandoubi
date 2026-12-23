import { ApiProperty } from '@nestjs/swagger';
import { IsEnum, IsString, Matches } from 'class-validator';
import { MONEY_PATTERN } from '@/modules/product/constants/money.constant';
import { ProductCategory } from '@/modules/product/enum/product-category.enum';

/**
 * Currency floors for one invoice category. Zero means any positive amount is enough.
 */
export class ReplaceOrderMinimumItemRequestDto {
  @ApiProperty({ description: 'Invoice category these floors belong to', enum: ProductCategory, example: ProductCategory.NATIONAL_MEDICINE })
  @IsEnum(ProductCategory)
  category!: ProductCategory;
  @ApiProperty({ description: 'Syrian-pound floor. The invoice may be sent when its pound total is above this.', example: '100000' })
  @IsString()
  @Matches(MONEY_PATTERN)
  minimumSyp!: string;
  @ApiProperty({ description: 'US-dollar floor. The invoice may be sent when its dollar total is above this.', example: '10' })
  @IsString()
  @Matches(MONEY_PATTERN)
  minimumUsd!: string;
}
