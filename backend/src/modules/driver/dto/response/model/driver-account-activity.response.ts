import { ApiProperty } from '@nestjs/swagger';
import { DriverAccountActivity } from '@/modules/driver/helpers/build-driver-account-activity.helper';
import { MoneyTotalResponse } from '@/modules/invoice/dto/response/model/money-total.response';

/**
 * Trip count and both-currency cash totals shown on a driver account card.
 */
export class DriverAccountActivityResponse {
  @ApiProperty({ example: 4 })
  readonly tripCount: number;
  @ApiProperty({ type: [MoneyTotalResponse] })
  readonly handedOver: readonly MoneyTotalResponse[];
  @ApiProperty({ type: [MoneyTotalResponse] })
  readonly held: readonly MoneyTotalResponse[];
  constructor(activity: DriverAccountActivity) {
    this.tripCount = activity.tripCount;
    this.handedOver = activity.handedOver.map((total) => new MoneyTotalResponse(total));
    this.held = activity.held.map((total) => new MoneyTotalResponse(total));
  }
}
