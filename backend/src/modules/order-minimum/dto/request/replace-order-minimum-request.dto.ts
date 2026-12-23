import { ApiProperty } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import { ArrayMaxSize, ArrayMinSize, ValidateNested } from 'class-validator';
import { ReplaceOrderMinimumItemRequestDto } from '@/modules/order-minimum/dto/request/replace-order-minimum-item-request.dto';

const CATEGORY_COUNT = 3;

/**
 * Floors for the national, foreign, and accessory invoices.
 */
export class ReplaceOrderMinimumRequestDto {
  @ApiProperty({ description: 'One floor pair for each invoice category', type: [ReplaceOrderMinimumItemRequestDto] })
  @ArrayMinSize(CATEGORY_COUNT)
  @ArrayMaxSize(CATEGORY_COUNT)
  @ValidateNested({ each: true })
  @Type(() => ReplaceOrderMinimumItemRequestDto)
  items!: ReplaceOrderMinimumItemRequestDto[];
}
