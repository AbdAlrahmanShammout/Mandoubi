import { Body, Controller, Get, Param, ParseIntPipe, Patch, Post, Query, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { Roles } from '@/common/decorators/route/roles.decorator';
import { RolesGuard } from '@/common/guards/roles.guard';
import { PageResponse } from '@/common/paging/page.response';
import { CreatePharmacyAccountRequestDto } from '@/modules/pharmacy/dto/request/create-pharmacy-account-request.dto';
import { ListPharmaciesQueryDto } from '@/modules/pharmacy/dto/request/list-pharmacies-query.dto';
import { ReviewPharmacyAccountRequestDto } from '@/modules/pharmacy/dto/request/review-pharmacy-account-request.dto';
import { UpdatePharmacyProfileRequestDto } from '@/modules/pharmacy/dto/request/update-pharmacy-profile-request.dto';
import { UpdatePharmacyStatusRequestDto } from '@/modules/pharmacy/dto/request/update-pharmacy-status-request.dto';
import { PharmacyResponse } from '@/modules/pharmacy/dto/response/model/pharmacy.response';
import { PharmacyReviewDecision } from '@/modules/pharmacy/enum/pharmacy-review-decision.enum';
import { PharmacyService } from '@/modules/pharmacy/pharmacy.service';
import { AccountRole } from '@/modules/user/enum/account-role.enum';
import { AccountStatus } from '@/modules/user/enum/account-status.enum';
import { JwtAuthGuard } from '@/modules/user/guards/jwt-auth.guard';

/**
 * Pharmacy accounts managed from the admin dashboard.
 */
@ApiTags('Admin pharmacies')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard, RolesGuard)
@Roles(AccountRole.ADMIN)
@Controller('admin/pharmacies')
export class PharmacyAdminController {
  constructor(private readonly pharmacyService: PharmacyService) {}
  /**
   * Creates an active pharmacy profile and its sign-in password.
   */
  @Post()
  @ApiOperation({ summary: 'Create a pharmacy account' })
  async createAccount(@Body() body: CreatePharmacyAccountRequestDto): Promise<PharmacyResponse> {
    const pharmacy = await this.pharmacyService.createAccount({ ...body, status: AccountStatus.ACTIVE });
    return new PharmacyResponse(pharmacy);
  }
  /**
   * Searches pharmacies by name, holder, mobile, address, or id.
   */
  @Get()
  @ApiOperation({ summary: 'Search pharmacy accounts' })
  async search(@Query() query: ListPharmaciesQueryDto): Promise<PageResponse<PharmacyResponse>> {
    const page = await this.pharmacyService.searchPharmacies(query);
    const activity = query.activity === true ? await this.pharmacyService.summarizeAccounts(page.items.map((pharmacy) => pharmacy.id)) : null;
    return new PageResponse(page.items.map((pharmacy) => new PharmacyResponse(pharmacy, activity?.get(pharmacy.id))), page.total, page.limit, page.offset);
  }
  /**
   * Reads one pharmacy profile.
   */
  @Get(':id')
  @ApiOperation({ summary: 'Read a pharmacy account' })
  async getPharmacy(@Param('id', ParseIntPipe) id: number): Promise<PharmacyResponse> {
    const pharmacy = await this.pharmacyService.getPharmacyById(id);
    return new PharmacyResponse(pharmacy);
  }
  /**
   * Approves or rejects a pending pharmacy application.
   */
  @Post(':id/review')
  @ApiOperation({ summary: 'Approve or reject a pharmacy application' })
  async review(@Param('id', ParseIntPipe) id: number, @Body() body: ReviewPharmacyAccountRequestDto): Promise<PharmacyResponse> {
    const pharmacy = await this.pharmacyService.reviewAccount({
      pharmacyId: id,
      decision: body.decision === PharmacyReviewDecision.APPROVE ? 'APPROVE' : 'REJECT',
      reason: body.reason,
    });
    return new PharmacyResponse(pharmacy);
  }
  /**
   * Replaces the pharmacy profile and optionally the password.
   */
  @Patch(':id')
  @ApiOperation({ summary: 'Update a pharmacy profile' })
  async updateProfile(
    @Param('id', ParseIntPipe) id: number,
    @Body() body: UpdatePharmacyProfileRequestDto,
  ): Promise<PharmacyResponse> {
    const pharmacy = await this.pharmacyService.updateProfile({ pharmacyId: id, ...body });
    return new PharmacyResponse(pharmacy);
  }
  /**
   * Enables or disables a pharmacy and its credential.
   */
  @Patch(':id/status')
  @ApiOperation({ summary: 'Change a pharmacy account status' })
  async updateStatus(
    @Param('id', ParseIntPipe) id: number,
    @Body() body: UpdatePharmacyStatusRequestDto,
  ): Promise<PharmacyResponse> {
    const pharmacy = await this.pharmacyService.updateAccountStatus({ pharmacyId: id, status: body.status });
    return new PharmacyResponse(pharmacy);
  }
}
