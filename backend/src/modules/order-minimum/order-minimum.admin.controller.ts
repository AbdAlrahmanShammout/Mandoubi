import { Body, Controller, Get, Put, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { Roles } from '@/common/decorators/route/roles.decorator';
import { RolesGuard } from '@/common/guards/roles.guard';
import { ReplaceOrderMinimumRequestDto } from '@/modules/order-minimum/dto/request/replace-order-minimum-request.dto';
import { OrderMinimumResponse } from '@/modules/order-minimum/dto/response/model/order-minimum.response';
import { OrderMinimumService } from '@/modules/order-minimum/order-minimum.service';
import { AccountRole } from '@/modules/user/enum/account-role.enum';
import { JwtAuthGuard } from '@/modules/user/guards/jwt-auth.guard';

/**
 * The minimum order value managed from the admin dashboard.
 */
@ApiTags('Admin order minimum')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard, RolesGuard)
@Roles(AccountRole.ADMIN)
@Controller('admin/order-minimum')
export class OrderMinimumAdminController {
  constructor(private readonly orderMinimumService: OrderMinimumService) {}
  /**
   * Reads the current floors. Unset floors are zero.
   */
  @Get()
  @ApiOperation({ summary: 'Read the order minimum' })
  async getMinimum(): Promise<OrderMinimumResponse> {
    const minimum = await this.orderMinimumService.getOrderMinimum();
    return new OrderMinimumResponse(minimum);
  }
  /**
   * Replaces both currency floors.
   */
  @Put()
  @ApiOperation({ summary: 'Replace the order minimum' })
  async replace(@Body() body: ReplaceOrderMinimumRequestDto): Promise<OrderMinimumResponse> {
    const minimum = await this.orderMinimumService.replaceOrderMinimum(body);
    return new OrderMinimumResponse(minimum);
  }
}
