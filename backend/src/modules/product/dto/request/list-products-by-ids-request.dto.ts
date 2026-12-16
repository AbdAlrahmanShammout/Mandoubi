import { ApiProperty } from '@nestjs/swagger';
import { ArrayMaxSize, ArrayUnique, IsArray, IsInt, Min } from 'class-validator';

const MAX_PRODUCT_IDS = 500;

/**
 * Product ids whose current stock the order review needs.
 */
export class ListProductsByIdsRequestDto {
  @ApiProperty({ description: 'Product ids to load', example: [1, 2], type: [Number], maxItems: MAX_PRODUCT_IDS })
  @IsArray()
  @ArrayUnique()
  @ArrayMaxSize(MAX_PRODUCT_IDS)
  @IsInt({ each: true })
  @Min(1, { each: true })
  ids!: number[];
}
