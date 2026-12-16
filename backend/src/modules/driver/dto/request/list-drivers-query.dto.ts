import { ApiPropertyOptional } from '@nestjs/swagger';
import { Transform } from 'class-transformer';
import { IsBoolean, IsEnum, IsIn, IsOptional } from 'class-validator';
import { PageQueryDto } from '@/common/paging/page-query.dto';
import { DriverLedgerFilter } from '@/modules/driver/enum/driver-ledger-filter.enum';
import { AccountStatus } from '@/modules/user/enum/account-status.enum';

const DRIVER_SORT_FIELDS = ['name', 'mobileNumber', 'status'] as const;

/**
 * Driver search. Name, mobile, and id are applied before paging.
 */
export class ListDriversQueryDto extends PageQueryDto {
  @ApiPropertyOptional({ enum: AccountStatus })
  @IsOptional()
  @IsEnum(AccountStatus)
  status?: AccountStatus;
  @ApiPropertyOptional({ enum: DriverLedgerFilter })
  @IsOptional()
  @IsEnum(DriverLedgerFilter)
  ledger?: DriverLedgerFilter;
  @ApiPropertyOptional({ description: 'Include trip counts and both-currency cash totals for each row.' })
  @IsOptional()
  @Transform(({ value }: { value: unknown }) => value === true || value === 'true')
  @IsBoolean()
  activity?: boolean;
  @ApiPropertyOptional({ enum: DRIVER_SORT_FIELDS })
  @IsOptional()
  @IsIn(DRIVER_SORT_FIELDS)
  sortBy?: (typeof DRIVER_SORT_FIELDS)[number];
  @ApiPropertyOptional({ enum: ['asc', 'desc'] })
  @IsOptional()
  @IsIn(['asc', 'desc'])
  sortDirection?: 'asc' | 'desc';
}
