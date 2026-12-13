import { ApiProperty } from '@nestjs/swagger';
import { BaseModelResponse } from '@/common/base/base-model.response';
import { AreaEntity } from '@/modules/location/entity/area.entity';

/**
 * District returned with its governorate.
 */
export class AreaResponse extends BaseModelResponse {
  @ApiProperty({ example: 'المزة' })
  readonly name: string;
  @ApiProperty({ example: 1 })
  readonly governorateId: number;
  @ApiProperty({ example: 'دمشق' })
  readonly governorateName: string;
  @ApiProperty({ example: 2 })
  readonly pharmacyCount: number;
  constructor(area: AreaEntity) {
    super(area);
    this.name = area.name;
    this.governorateId = area.governorateId;
    this.governorateName = area.governorateName;
    this.pharmacyCount = area.pharmacyCount;
  }
}
