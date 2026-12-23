import { Controller, Get, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { Roles } from '@/common/decorators/route/roles.decorator';
import { RolesGuard } from '@/common/guards/roles.guard';
import { OrderMinimumResponse } from '@/modules/order-minimum/dto/response/model/order-minimum.response';
import { OrderMinimumService } from '@/modules/order-minimum/order-minimum.service';
import { PharmacySessionGuard } from '@/modules/pharmacy/guards/pharmacy-session.guard';
import { AccountRole } from '@/modules/user/enum/account-role.enum';
import { JwtAuthGuard } from '@/modules/user/guards/jwt-auth.guard';

/**
 * The category invoice minimums shown before a pharmacy sends an order.
 */
@ApiTags('Pharmacy order minimum')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard, PharmacySessionGuard, RolesGuard)
@Roles(AccountRole.PHARMACY)
@Controller('pharmacy/order-minimum')
export class OrderMinimumPharmacyController {
  constructor(private readonly orderMinimumService: OrderMinimumService) {}
  /**
   * Reads the floors each invoice of the signed-in pharmacy must clear.
   */
  @Get()
  @ApiOperation({ summary: 'Read the invoice minimums' })
  async getMinimum(): Promise<OrderMinimumResponse> {
    const minimums = await this.orderMinimumService.listOrderMinimums();
    return new OrderMinimumResponse(minimums);
  }
}
