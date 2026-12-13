import { Body, Controller, Get, HttpCode, Param, ParseIntPipe, Patch, Post, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { Roles } from '@/common/decorators/route/roles.decorator';
import { RolesGuard } from '@/common/guards/roles.guard';
import { DeleteGovernorateRequestDto } from '@/modules/location/dto/request/delete-governorate-request.dto';
import { GovernorateNameRequestDto } from '@/modules/location/dto/request/governorate-name-request.dto';
import { GovernorateResponse } from '@/modules/location/dto/response/governorate.response';
import { GovernorateService } from '@/modules/location/governorate.service';
import { AccountRole } from '@/modules/user/enum/account-role.enum';
import { JwtAuthGuard } from '@/modules/user/guards/jwt-auth.guard';

/**
 * Governorates managed from the admin settings.
 */
@ApiTags('Admin governorates')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard, RolesGuard)
@Roles(AccountRole.ADMIN)
@Controller('admin/governorates')
export class GovernorateAdminController {
  constructor(private readonly governorateService: GovernorateService) {}
  /**
   * Opens a governorate.
   */
  @Post()
  @ApiOperation({ summary: 'Create a governorate' })
  async create(@Body() body: GovernorateNameRequestDto): Promise<GovernorateResponse> {
    const governorate = await this.governorateService.createGovernorate(body.name);
    return new GovernorateResponse(governorate);
  }
  /**
   * Lists every governorate.
   */
  @Get()
  @ApiOperation({ summary: 'List governorates' })
  async list(): Promise<GovernorateResponse[]> {
    const governorates = await this.governorateService.listGovernorates();
    return governorates.map((governorate) => new GovernorateResponse(governorate));
  }
  /**
   * Renames a governorate.
   */
  @Patch(':id')
  @ApiOperation({ summary: 'Rename a governorate' })
  async rename(@Param('id', ParseIntPipe) id: number, @Body() body: GovernorateNameRequestDto): Promise<GovernorateResponse> {
    const governorate = await this.governorateService.renameGovernorate({ id, name: body.name });
    return new GovernorateResponse(governorate);
  }
  /**
   * Deletes a governorate, moving pharmacies when any still use it.
   */
  @Post(':id/deletion')
  @HttpCode(204)
  @ApiOperation({ summary: 'Delete a governorate' })
  async remove(@Param('id', ParseIntPipe) id: number, @Body() body: DeleteGovernorateRequestDto): Promise<void> {
    await this.governorateService.deleteGovernorate({
      id,
      replacementGovernorateId: body.replacementGovernorateId,
      replacementAreaId: body.replacementAreaId,
    });
  }
}
