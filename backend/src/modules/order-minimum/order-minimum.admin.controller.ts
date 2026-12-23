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
 * The category invoice minimums managed from the admin dashboard.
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
  @ApiOperation({ summary: 'Read the invoice minimums' })
  async getMinimum(): Promise<OrderMinimumResponse> {
    const minimums = await this.orderMinimumService.listOrderMinimums();
    return new OrderMinimumResponse(minimums);
  }
  /**
   * Replaces the floors of every category.
   */
  @Put()
  @ApiOperation({ summary: 'Replace the invoice minimums' })
  async replace(@Body() body: ReplaceOrderMinimumRequestDto): Promise<OrderMinimumResponse> {
    const minimums = await this.orderMinimumService.replaceOrderMinimums(body);
    return new OrderMinimumResponse(minimums);
  }
}
