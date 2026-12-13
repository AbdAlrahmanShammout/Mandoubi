import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { BaseModelResponse } from '@/common/base/base-model.response';
import { DriverAccountActivity } from '@/modules/driver/helpers/build-driver-account-activity.helper';
import { DriverAccountActivityResponse } from '@/modules/driver/dto/response/model/driver-account-activity.response';
import { DriverEntity } from '@/modules/driver/entity/driver.entity';
import { AccountStatus } from '@/modules/user/enum/account-status.enum';

/**
 * Driver profile returned to the admin dashboard.
 */
export class DriverResponse extends BaseModelResponse {
  @ApiProperty({ example: 'Ahmad Ali' })
  readonly name: string;
  @ApiProperty({ example: '0999765432' })
  readonly mobileNumber: string;
  @ApiProperty({ enum: AccountStatus, example: AccountStatus.ACTIVE })
  readonly status: AccountStatus;
  @ApiPropertyOptional({ type: DriverAccountActivityResponse })
  readonly account?: DriverAccountActivityResponse;
  constructor(driver: DriverEntity, account?: DriverAccountActivity) {
    super(driver);
    this.name = driver.name;
    this.mobileNumber = driver.mobileNumber;
    this.status = driver.status;
    this.account = account === undefined ? undefined : new DriverAccountActivityResponse(account);
  }
}
