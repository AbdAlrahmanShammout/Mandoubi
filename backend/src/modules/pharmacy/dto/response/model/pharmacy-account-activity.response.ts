import { ApiProperty } from '@nestjs/swagger';
import { MoneyTotalResponse } from '@/modules/invoice/dto/response/model/money-total.response';
import { OrderStatusCount, PharmacyAccountActivity } from '@/modules/pharmacy/helpers/build-pharmacy-account-activity.helper';
import { OrderStatus } from '@/modules/order/enum/order-status.enum';

/**
 * Count of orders in one derived status.
 */
export class OrderStatusCountResponse {
  @ApiProperty({ enum: OrderStatus, example: OrderStatus.COMPLETED })
  readonly status: OrderStatus;
  @ApiProperty({ example: 3 })
  readonly count: number;
  constructor(count: OrderStatusCount) {
    this.status = count.status;
    this.count = count.count;
  }
}

/**
 * Order counts and both-currency balances shown on a pharmacy account card.
 */
export class PharmacyAccountActivityResponse {
  @ApiProperty({ example: 6 })
  readonly orderCount: number;
  @ApiProperty({ type: [OrderStatusCountResponse] })
  readonly ordersByStatus: readonly OrderStatusCountResponse[];
  @ApiProperty({ type: [MoneyTotalResponse] })
  readonly drawn: readonly MoneyTotalResponse[];
  @ApiProperty({ type: [MoneyTotalResponse] })
  readonly outstanding: readonly MoneyTotalResponse[];
  constructor(activity: PharmacyAccountActivity) {
    this.orderCount = activity.orderCount;
    this.ordersByStatus = activity.ordersByStatus.map((count) => new OrderStatusCountResponse(count));
    this.drawn = activity.drawn.map((total) => new MoneyTotalResponse(total));
    this.outstanding = activity.outstanding.map((total) => new MoneyTotalResponse(total));
  }
}
