import { ApiProperty } from '@nestjs/swagger';
import { IsIn } from 'class-validator';
import { AccountStatus } from '@/modules/user/enum/account-status.enum';

/**
 * Next status for an administrator account.
 */
export class UpdateAdminStatusRequestDto {
  @ApiProperty({ description: 'Next account status', enum: [AccountStatus.ACTIVE, AccountStatus.DISABLED], example: AccountStatus.DISABLED })
  @IsIn([AccountStatus.ACTIVE, AccountStatus.DISABLED])
  status!: AccountStatus;
}
