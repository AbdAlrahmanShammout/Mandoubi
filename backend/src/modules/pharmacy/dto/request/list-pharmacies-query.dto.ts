import { ApiPropertyOptional } from '@nestjs/swagger';
import { IsEnum, IsOptional } from 'class-validator';
import { PageQueryDto } from '@/common/paging/page-query.dto';
import { PharmacyLedgerFilter } from '@/modules/pharmacy/enum/pharmacy-ledger-filter.enum';
import { AccountStatus } from '@/modules/user/enum/account-status.enum';

/**
 * Pharmacy search. Name, mobile, address, and id are applied before paging.
 */
export class ListPharmaciesQueryDto extends PageQueryDto {
  @ApiPropertyOptional({ enum: AccountStatus })
  @IsOptional()
  @IsEnum(AccountStatus)
  status?: AccountStatus;
  @ApiPropertyOptional({ enum: PharmacyLedgerFilter })
  @IsOptional()
  @IsEnum(PharmacyLedgerFilter)
  ledger?: PharmacyLedgerFilter;
}
