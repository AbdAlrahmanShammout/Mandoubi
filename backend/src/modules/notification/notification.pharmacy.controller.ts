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
import { PharmacySessionGuard } from '@/modules/pharmacy/guards/pharmacy-session.guard';
import { AccountRole } from '@/modules/user/enum/account-role.enum';
import { UserEntity } from '@/modules/user/entity/user.entity';
import { JwtAuthGuard } from '@/modules/user/guards/jwt-auth.guard';
import { UserService } from '@/modules/user/user.service';

/**
 * Inbox for the signed-in pharmacy.
 */
@ApiTags('Pharmacy notifications')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard, PharmacySessionGuard, RolesGuard)
@Roles(AccountRole.PHARMACY)
@Controller('pharmacy/notifications')
export class NotificationPharmacyController {
  constructor(
    private readonly notificationService: NotificationService,
    private readonly userService: UserService,
  ) {}
  /**
   * Counts notifications this pharmacy has not read.
   */
  @Get('unread-count')
  @ApiOperation({ summary: 'Count unread pharmacy notifications' })
  async countUnread(@LoggedInUser() currentUser: Principal): Promise<UnreadCountResponse> {
    const pharmacyId = await this.readPharmacyId(currentUser.id);
    const count = await this.notificationService.countUnread(NotificationAudience.PHARMACY, pharmacyId);
    return new UnreadCountResponse(count);
  }
  /**
   * Lists one page of notifications for the signed-in pharmacy.
   */
  @Get()
  @ApiOperation({ summary: 'List pharmacy notifications' })
  async list(@LoggedInUser() currentUser: Principal, @Query() query: ListNotificationsQueryDto): Promise<PageResponse<NotificationResponse>> {
    const pharmacyId = await this.readPharmacyId(currentUser.id);
    const page = await this.notificationService.search({
      audience: NotificationAudience.PHARMACY,
      audienceId: pharmacyId,
      kind: query.kind,
      read: query.read,
      limit: query.limit,
      offset: query.offset,
    });
    return new PageResponse(page.items.map((notification) => new NotificationResponse(notification)), page.total, page.limit, page.offset);
  }
  /**
   * Marks every unread pharmacy notification as read.
   */
  @Post('read')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Mark every pharmacy notification as read' })
  async markAllRead(@LoggedInUser() currentUser: Principal): Promise<NotificationReadResultResponse> {
    const pharmacyId = await this.readPharmacyId(currentUser.id);
    const updated = await this.notificationService.markAllRead(NotificationAudience.PHARMACY, pharmacyId);
    return new NotificationReadResultResponse(updated);
  }
  /**
   * Marks one pharmacy notification as read.
   */
  @Post(':id/read')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Mark a pharmacy notification as read' })
  async markRead(@LoggedInUser() currentUser: Principal, @Param('id', ParseIntPipe) id: number): Promise<NotificationResponse> {
    const pharmacyId = await this.readPharmacyId(currentUser.id);
    const notification = await this.notificationService.markRead(id, NotificationAudience.PHARMACY, pharmacyId);
    return new NotificationResponse(notification);
  }
  private async readPharmacyId(userId: number): Promise<number> {
    const user = await this.userService.getUserById(userId);
    return requirePharmacyId(user);
  }
}

function requirePharmacyId(user: UserEntity): number {
  if (user.pharmacyId === null) {
    throw new UnauthenticatedException();
  }
  return user.pharmacyId;
}
