import { Controller, Get, HttpCode, HttpStatus, Param, ParseIntPipe, Post, Query, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { LoggedInUser } from '@/common/decorators/requests/logged-in-user.decorator';
import { Roles } from '@/common/decorators/route/roles.decorator';
import { RolesGuard } from '@/common/guards/roles.guard';
import { Principal } from '@/common/auth/principal.interface';
import { UnauthenticatedException } from '@/common/exceptions/unauthenticated.exception';
import { PageResponse } from '@/common/paging/page.response';
import { ListNotificationsQueryDto } from '@/modules/notification/dto/request/list-notifications-query.dto';
import { NotificationReadResultResponse } from '@/modules/notification/dto/response/model/notification-read-result.response';
import { NotificationResponse } from '@/modules/notification/dto/response/model/notification.response';
import { UnreadCountResponse } from '@/modules/notification/dto/response/model/unread-count.response';
import { NotificationAudience } from '@/modules/notification/enum/notification-audience.enum';
import { NotificationService } from '@/modules/notification/notification.service';
import { AccountRole } from '@/modules/user/enum/account-role.enum';
import { UserEntity } from '@/modules/user/entity/user.entity';
import { JwtAuthGuard } from '@/modules/user/guards/jwt-auth.guard';
import { UserService } from '@/modules/user/user.service';

/**
 * Inbox for the signed-in driver.
 */
@ApiTags('Driver notifications')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard, RolesGuard)
@Roles(AccountRole.DRIVER)
@Controller('driver/notifications')
export class NotificationDriverController {
  constructor(
    private readonly notificationService: NotificationService,
    private readonly userService: UserService,
  ) {}
  /**
   * Counts notifications this driver has not read.
   */
  @Get('unread-count')
  @ApiOperation({ summary: 'Count unread driver notifications' })
  async countUnread(@LoggedInUser() currentUser: Principal): Promise<UnreadCountResponse> {
    const driverId = await this.readDriverId(currentUser.id);
    const count = await this.notificationService.countUnread(NotificationAudience.DRIVER, driverId);
    return new UnreadCountResponse(count);
  }
  /**
   * Lists one page of notifications for the signed-in driver.
   */
  @Get()
  @ApiOperation({ summary: 'List driver notifications' })
  async list(@LoggedInUser() currentUser: Principal, @Query() query: ListNotificationsQueryDto): Promise<PageResponse<NotificationResponse>> {
    const driverId = await this.readDriverId(currentUser.id);
    const page = await this.notificationService.search({
      audience: NotificationAudience.DRIVER,
      audienceId: driverId,
      kind: query.kind,
      read: query.read,
      limit: query.limit,
      offset: query.offset,
    });
    return new PageResponse(page.items.map((notification) => new NotificationResponse(notification)), page.total, page.limit, page.offset);
  }
  /**
   * Marks every unread driver notification as read.
   */
  @Post('read')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Mark every driver notification as read' })
  async markAllRead(@LoggedInUser() currentUser: Principal): Promise<NotificationReadResultResponse> {
    const driverId = await this.readDriverId(currentUser.id);
    const updated = await this.notificationService.markAllRead(NotificationAudience.DRIVER, driverId);
    return new NotificationReadResultResponse(updated);
  }
  /**
   * Marks one driver notification as read.
   */
  @Post(':id/read')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Mark a driver notification as read' })
  async markRead(@LoggedInUser() currentUser: Principal, @Param('id', ParseIntPipe) id: number): Promise<NotificationResponse> {
    const driverId = await this.readDriverId(currentUser.id);
    const notification = await this.notificationService.markRead(id, NotificationAudience.DRIVER, driverId);
    return new NotificationResponse(notification);
  }
  private async readDriverId(userId: number): Promise<number> {
    const user = await this.userService.getUserById(userId);
    return requireDriverId(user);
  }
}

function requireDriverId(user: UserEntity): number {
  if (user.driverId === null) {
    throw new UnauthenticatedException();
  }
  return user.driverId;
}
