import { ApiProperty } from '@nestjs/swagger';
import { IsInt, Min } from 'class-validator';

/**
 * Order whose invoices are decided, and the driver who will deliver the approved ones.
 */
export class AssignDeliveryRequestDto {
  @ApiProperty({ description: 'Order to assign after every invoice is approved or rejected', example: 1 })
  @IsInt()
  @Min(1)
  orderId!: number;
  @ApiProperty({ description: 'Driver who receives the order', example: 1 })
  @IsInt()
  @Min(1)
  driverId!: number;
}
