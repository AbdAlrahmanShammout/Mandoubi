import { ApiProperty } from '@nestjs/swagger';
import { OrderMinimumEntity } from '@/modules/order-minimum/entity/order-minimum.entity';

/**
 * Minimum order value returned to an administrator or a pharmacy.
 */
export class OrderMinimumResponse {
  @ApiProperty({ example: '100000.00' })
  readonly minimumSyp: string;
  @ApiProperty({ example: '10.00' })
  readonly minimumUsd: string;
  @ApiProperty({ example: '2026-12-13T00:00:00.000Z', nullable: true })
  readonly updatedAt: Date | null;
  constructor(minimum: OrderMinimumEntity) {
    this.minimumSyp = minimum.minimumSyp;
    this.minimumUsd = minimum.minimumUsd;
    this.updatedAt = minimum.updatedAt;
  }
}
