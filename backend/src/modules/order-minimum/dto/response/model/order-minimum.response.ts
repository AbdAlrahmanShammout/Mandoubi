import { ApiProperty } from '@nestjs/swagger';
import { OrderMinimumItemResponse } from '@/modules/order-minimum/dto/response/model/order-minimum-item.response';
import { OrderMinimumEntity } from '@/modules/order-minimum/entity/order-minimum.entity';

/**
 * Category invoice minimums returned to an administrator or a pharmacy.
 */
export class OrderMinimumResponse {
  @ApiProperty({ type: [OrderMinimumItemResponse] })
  readonly items: OrderMinimumItemResponse[];
  constructor(minimums: readonly OrderMinimumEntity[]) {
    this.items = minimums.map((minimum) => new OrderMinimumItemResponse(minimum));
  }
}
