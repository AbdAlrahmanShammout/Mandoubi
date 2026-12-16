import { Controller, Get, HttpCode, HttpStatus, Param, ParseIntPipe, Post, Query, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { Roles } from '@/common/decorators/route/roles.decorator';
import { RolesGuard } from '@/common/guards/roles.guard';
import { PageResponse } from '@/common/paging/page.response';
import { ListNotificationsQueryDto } from '@/modules/notification/dto/request/list-notifications-query.dto';
import { NotificationReadResultResponse } from '@/modules/notification/dto/response/model/notification-read-result.response';
import { NotificationResponse } from '@/modules/notification/dto/response/model/notification.response';
import { UnreadCountResponse } from '@/modules/notification/dto/response/model/unread-count.response';
import { NotificationAudience } from '@/modules/notification/enum/notification-audience.enum';
import { NotificationService } from '@/modules/notification/notification.service';
import { AccountRole } from '@/modules/user/enum/account-role.enum';
import { JwtAuthGuard } from '@/modules/user/guards/jwt-auth.guard';

/**
 * Shared admin inbox.
 */
@ApiTags('Admin notifications')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard, RolesGuard)
@Roles(AccountRole.ADMIN)
@Controller('admin/notifications')
export class NotificationAdminController {
  constructor(private readonly notificationService: NotificationService) {}
  /**
   * Counts notifications the administration has not read.
   */
  @Get('unread-count')
  @ApiOperation({ summary: 'Count unread admin notifications' })
  async countUnread(): Promise<UnreadCountResponse> {
    const count = await this.notificationService.countUnread(NotificationAudience.ADMIN, null);
    return new UnreadCountResponse(count);
  }
  /**
   * Lists one page of notifications addressed to the administration.
   */
  @Get()
  @ApiOperation({ summary: 'List admin notifications' })
  async list(@Query() query: ListNotificationsQueryDto): Promise<PageResponse<NotificationResponse>> {
    const page = await this.notificationService.search({
      audience: NotificationAudience.ADMIN,
      audienceId: null,
      kind: query.kind,
      read: query.read,
      sortBy: query.sortBy,
      sortDirection: query.sortDirection,
      limit: query.limit,
      offset: query.offset,
    });
    return new PageResponse(page.items.map((notification) => new NotificationResponse(notification)), page.total, page.limit, page.offset);
  }
  /**
   * Marks every unread admin notification as read.
   */
  @Post('read')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Mark every admin notification as read' })
  async markAllRead(): Promise<NotificationReadResultResponse> {
    const updated = await this.notificationService.markAllRead(NotificationAudience.ADMIN, null);
    return new NotificationReadResultResponse(updated);
  }
  /**
   * Marks one admin notification as read.
   */
  @Post(':id/read')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Mark an admin notification as read' })
  async markRead(@Param('id', ParseIntPipe) id: number): Promise<NotificationResponse> {
    const notification = await this.notificationService.markRead(id, NotificationAudience.ADMIN, null);
    return new NotificationResponse(notification);
  }
}
