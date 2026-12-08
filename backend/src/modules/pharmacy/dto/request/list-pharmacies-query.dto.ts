import { ApiPropertyOptional } from '@nestjs/swagger';
import { IsEnum, IsOptional } from 'class-validator';
import { PageQueryDto } from '@/common/paging/page-query.dto';
import { AccountStatus } from '@/modules/user/enum/account-status.enum';

/**
 * Pharmacy search. Name, mobile, address, and id are applied before paging.
 */
export class ListPharmaciesQueryDto extends PageQueryDto {
  @ApiPropertyOptional({ enum: AccountStatus })
  @IsOptional()
  @IsEnum(AccountStatus)
  status?: AccountStatus;
}
