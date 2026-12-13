import { Body, Controller, Get, HttpCode, Param, ParseIntPipe, Patch, Post, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { Roles } from '@/common/decorators/route/roles.decorator';
import { RolesGuard } from '@/common/guards/roles.guard';
import { AreaService } from '@/modules/location/area.service';
import { AreaNameRequestDto } from '@/modules/location/dto/request/area-name-request.dto';
import { DeleteAreaRequestDto } from '@/modules/location/dto/request/delete-area-request.dto';
import { AreaResponse } from '@/modules/location/dto/response/area.response';
import { AccountRole } from '@/modules/user/enum/account-role.enum';
import { JwtAuthGuard } from '@/modules/user/guards/jwt-auth.guard';

/**
 * Districts managed from the admin settings.
 */
@ApiTags('Admin areas')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard, RolesGuard)
@Roles(AccountRole.ADMIN)
@Controller('admin')
export class AreaAdminController {
  constructor(private readonly areaService: AreaService) {}
  /**
   * Lists every district, for replacement pickers.
   */
  @Get('areas')
  @ApiOperation({ summary: 'List areas' })
  async listAll(): Promise<AreaResponse[]> {
    const areas = await this.areaService.listAreas();
    return areas.map((area) => new AreaResponse(area));
  }
  /**
   * Lists the districts of one governorate.
   */
  @Get('governorates/:governorateId/areas')
  @ApiOperation({ summary: 'List areas in a governorate' })
  async listByGovernorate(@Param('governorateId', ParseIntPipe) governorateId: number): Promise<AreaResponse[]> {
    const areas = await this.areaService.listAreas(governorateId);
    return areas.map((area) => new AreaResponse(area));
  }
  /**
   * Opens a district under a governorate.
   */
  @Post('governorates/:governorateId/areas')
  @ApiOperation({ summary: 'Create an area' })
  async create(
    @Param('governorateId', ParseIntPipe) governorateId: number,
    @Body() body: AreaNameRequestDto,
  ): Promise<AreaResponse> {
    const area = await this.areaService.createArea({ governorateId, name: body.name });
    return new AreaResponse(area);
  }
  /**
   * Renames a district.
   */
  @Patch('areas/:id')
  @ApiOperation({ summary: 'Rename an area' })
  async rename(@Param('id', ParseIntPipe) id: number, @Body() body: AreaNameRequestDto): Promise<AreaResponse> {
    const area = await this.areaService.renameArea({ id, name: body.name });
    return new AreaResponse(area);
  }
  /**
   * Deletes a district, moving pharmacies when any still use it.
   */
  @Post('areas/:id/deletion')
  @HttpCode(204)
  @ApiOperation({ summary: 'Delete an area' })
  async remove(@Param('id', ParseIntPipe) id: number, @Body() body: DeleteAreaRequestDto): Promise<void> {
    await this.areaService.deleteArea({ id, replacementAreaId: body.replacementAreaId });
  }
}
