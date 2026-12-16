import { Body, Controller, Get, Param, ParseIntPipe, Patch, Post, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { Principal } from '@/common/auth/principal.interface';
import { LoggedInUser } from '@/common/decorators/requests/logged-in-user.decorator';
import { Roles } from '@/common/decorators/route/roles.decorator';
import { RolesGuard } from '@/common/guards/roles.guard';
import { CreateAdminAccountRequestDto } from '@/modules/user/dto/request/create-admin-account-request.dto';
import { UpdateAdminStatusRequestDto } from '@/modules/user/dto/request/update-admin-status-request.dto';
import { UserResponse } from '@/modules/user/dto/response/model/user.response';
import { AccountRole } from '@/modules/user/enum/account-role.enum';
import { JwtAuthGuard } from '@/modules/user/guards/jwt-auth.guard';
import { UserService } from '@/modules/user/user.service';

/**
 * Administrator accounts managed from the admin dashboard.
 */
@ApiTags('Admin accounts')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard, RolesGuard)
@Roles(AccountRole.ADMIN)
@Controller('admin/admins')
export class UserAdminController {
  constructor(private readonly userService: UserService) {}
  /**
   * Lists every administrator sign-in.
   */
  @Get()
  @ApiOperation({ summary: 'List administrator accounts' })
  async list(): Promise<UserResponse[]> {
    const admins = await this.userService.listAdmins();
    return admins.map((admin) => new UserResponse(admin));
  }
  /**
   * Creates another administrator who can sign in to this dashboard.
   */
  @Post()
  @ApiOperation({ summary: 'Create an administrator account' })
  async create(@Body() body: CreateAdminAccountRequestDto): Promise<UserResponse> {
    const admin = await this.userService.createAdmin(body);
    return new UserResponse(admin);
  }
  /**
   * Enables or disables an administrator other than the caller.
   */
  @Patch(':id/status')
  @ApiOperation({ summary: 'Change an administrator account status' })
  async updateStatus(
    @LoggedInUser() currentUser: Principal,
    @Param('id', ParseIntPipe) id: number,
    @Body() body: UpdateAdminStatusRequestDto,
  ): Promise<UserResponse> {
    const admin = await this.userService.updateAdminStatus({
      adminId: id,
      actorId: currentUser.id,
      status: body.status,
    });
    return new UserResponse(admin);
  }
}
