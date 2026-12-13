import { Body, Controller, HttpCode, Post } from '@nestjs/common';
import { ApiOperation, ApiTags } from '@nestjs/swagger';
import { CreatePharmacyAccountRequestDto } from '@/modules/pharmacy/dto/request/create-pharmacy-account-request.dto';
import { PharmacyResponse } from '@/modules/pharmacy/dto/response/model/pharmacy.response';
import { PharmacyService } from '@/modules/pharmacy/pharmacy.service';
import { AccountStatus } from '@/modules/user/enum/account-status.enum';

/**
 * Public pharmacy applications. The account stays pending until an administrator reviews it.
 */
@ApiTags('Pharmacy registration')
@Controller('pharmacy/registrations')
export class PharmacyRegistrationController {
  constructor(private readonly pharmacyService: PharmacyService) {}
  /**
   * Opens a pending pharmacy account from the pharmacy app.
   */
  @Post()
  @HttpCode(201)
  @ApiOperation({ summary: 'Register a pharmacy account' })
  async register(@Body() body: CreatePharmacyAccountRequestDto): Promise<PharmacyResponse> {
    const pharmacy = await this.pharmacyService.createAccount({ ...body, status: AccountStatus.PENDING });
    return new PharmacyResponse(pharmacy);
  }
}
