import { ApiProperty } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import { IsInt, Min } from 'class-validator';

/**
 * Paid quantity an administrator sets on a pending invoice line.
 */
export class UpdateInvoiceItemRequestDto {
  @ApiProperty({ description: 'Paid quantity after review', example: 6 })
  @Type(() => Number)
  @IsInt()
  @Min(1)
  paidQuantity!: number;
}
