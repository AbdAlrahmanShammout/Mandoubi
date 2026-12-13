import { Controller, Get, Param, ParseIntPipe } from '@nestjs/common';
import { ApiOperation, ApiTags } from '@nestjs/swagger';
import { AreaService } from '@/modules/location/area.service';
import { AreaResponse } from '@/modules/location/dto/response/area.response';
import { GovernorateResponse } from '@/modules/location/dto/response/governorate.response';
import { GovernorateService } from '@/modules/location/governorate.service';

/**
 * Public address lists used by the pharmacy registration form.
 */
@ApiTags('Pharmacy locations')
@Controller('pharmacy')
export class LocationPharmacyController {
  constructor(
    private readonly governorateService: GovernorateService,
    private readonly areaService: AreaService,
  ) {}
  /**
   * Lists governorates a new pharmacy can select.
   */
  @Get('governorates')
  @ApiOperation({ summary: 'List governorates' })
  async listGovernorates(): Promise<GovernorateResponse[]> {
    const governorates = await this.governorateService.listGovernorates();
    return governorates.map((governorate) => new GovernorateResponse(governorate));
  }
  /**
   * Lists the districts of one governorate.
   */
  @Get('governorates/:governorateId/areas')
  @ApiOperation({ summary: 'List areas in a governorate' })
  async listAreas(@Param('governorateId', ParseIntPipe) governorateId: number): Promise<AreaResponse[]> {
    const areas = await this.areaService.listAreas(governorateId);
    return areas.map((area) => new AreaResponse(area));
  }
}
