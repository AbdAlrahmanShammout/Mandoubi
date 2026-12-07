import { ApiPropertyOptional } from '@nestjs/swagger';
import { IsEnum, IsOptional } from 'class-validator';
import { PageQueryDto } from '@/common/paging/page-query.dto';
import { NotificationKind } from '@/modules/notification/enum/notification-kind.enum';
import { NotificationReadFilter } from '@/modules/notification/enum/notification-read-filter.enum';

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
}
