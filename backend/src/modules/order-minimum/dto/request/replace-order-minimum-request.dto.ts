import { ApiProperty } from '@nestjs/swagger';
import { IsString, Matches } from 'class-validator';
import { MONEY_PATTERN } from '@/modules/product/constants/money.constant';

/**
 * Both currency floors for a pharmacy order. Zero means any positive amount is enough.
 */
export class ReplaceOrderMinimumRequestDto {
  @ApiProperty({ description: 'Syrian-pound floor. The order may be sent when its pound total is above this.', example: '100000' })
  @IsString()
  @Matches(MONEY_PATTERN)
  minimumSyp!: string;
  @ApiProperty({ description: 'US-dollar floor. The order may be sent when its dollar total is above this.', example: '10' })
  @IsString()
  @Matches(MONEY_PATTERN)
  minimumUsd!: string;
}
