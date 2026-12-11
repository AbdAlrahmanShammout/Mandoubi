import { Controller, Get, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { LoggedInUser } from '@/common/decorators/requests/logged-in-user.decorator';
import { Roles } from '@/common/decorators/route/roles.decorator';
import { RolesGuard } from '@/common/guards/roles.guard';
import { Principal } from '@/common/auth/principal.interface';
import { UnauthenticatedException } from '@/common/exceptions/unauthenticated.exception';
import { DriverPositionResponse } from '@/modules/driver-settlement/dto/response/model/driver-position.response';
import { DriverSettlementService } from '@/modules/driver-settlement/driver-settlement.service';
import { AccountRole } from '@/modules/user/enum/account-role.enum';
import { UserEntity } from '@/modules/user/entity/user.entity';
import { JwtAuthGuard } from '@/modules/user/guards/jwt-auth.guard';
import { UserService } from '@/modules/user/user.service';

/**
 * Cash the signed-in driver still holds and must hand to the platform.
 */
@ApiTags('Driver settlement')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard, RolesGuard)
@Roles(AccountRole.DRIVER)
@Controller('driver/settlement')
export class DriverSettlementDriverController {
  constructor(
    private readonly driverSettlementService: DriverSettlementService,
    private readonly userService: UserService,
  ) {}
  /**
   * Reads the signed-in driver's collections and the amount still held.
   */
  @Get()
  @ApiOperation({ summary: 'Read the signed-in driver cash position' })
  async getOwnPosition(@LoggedInUser() currentUser: Principal): Promise<DriverPositionResponse> {
    const driverId = await this.readDriverId(currentUser.id);
    const position = await this.driverSettlementService.getPosition(driverId);
    return new DriverPositionResponse(position);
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
