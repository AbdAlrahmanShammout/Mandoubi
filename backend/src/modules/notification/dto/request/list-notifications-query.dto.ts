import { ApiPropertyOptional } from '@nestjs/swagger';
import { IsEnum, IsIn, IsOptional } from 'class-validator';
import { PageQueryDto } from '@/common/paging/page-query.dto';
import { NotificationKind } from '@/modules/notification/enum/notification-kind.enum';
import { NotificationReadFilter } from '@/modules/notification/enum/notification-read-filter.enum';

const NOTIFICATION_SORT_FIELDS = ['title', 'kind', 'createdAt', 'read'] as const;

/**
 * Inbox page. Kind and read state are applied before the page is cut.
 */
export class ListNotificationsQueryDto extends PageQueryDto {
  @ApiPropertyOptional({ enum: NotificationKind })
  @IsOptional()
  @IsEnum(NotificationKind)
  kind?: NotificationKind;
  @ApiPropertyOptional({ enum: NotificationReadFilter })
  @IsOptional()
  @IsEnum(NotificationReadFilter)
  read?: NotificationReadFilter;
  @ApiPropertyOptional({ enum: NOTIFICATION_SORT_FIELDS })
  @IsOptional()
  @IsIn(NOTIFICATION_SORT_FIELDS)
  sortBy?: (typeof NOTIFICATION_SORT_FIELDS)[number];
  @ApiPropertyOptional({ enum: ['asc', 'desc'] })
  @IsOptional()
  @IsIn(['asc', 'desc'])
  sortDirection?: 'asc' | 'desc';
}
