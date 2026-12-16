import { ApiPropertyOptional } from '@nestjs/swagger';
import { Transform } from 'class-transformer';
import { IsBoolean, IsEnum, IsIn, IsOptional } from 'class-validator';
import { PageQueryDto } from '@/common/paging/page-query.dto';
import { PharmacyLedgerFilter } from '@/modules/pharmacy/enum/pharmacy-ledger-filter.enum';
import { AccountStatus } from '@/modules/user/enum/account-status.enum';

const PHARMACY_SORT_FIELDS = ['name', 'address', 'mobileNumber', 'status'] as const;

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
  @ApiPropertyOptional({ description: 'Include order counts and both-currency balances for each row.' })
  @IsOptional()
  @Transform(({ value }: { value: unknown }) => value === true || value === 'true')
  @IsBoolean()
  activity?: boolean;
  @ApiPropertyOptional({ enum: PHARMACY_SORT_FIELDS })
  @IsOptional()
  @IsIn(PHARMACY_SORT_FIELDS)
  sortBy?: (typeof PHARMACY_SORT_FIELDS)[number];
  @ApiPropertyOptional({ enum: ['asc', 'desc'] })
  @IsOptional()
  @IsIn(['asc', 'desc'])
  sortDirection?: 'asc' | 'desc';
}
