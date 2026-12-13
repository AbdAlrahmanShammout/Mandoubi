import { ApiProperty } from '@nestjs/swagger';
import { BaseModelResponse } from '@/common/base/base-model.response';
import { GovernorateEntity } from '@/modules/location/entity/governorate.entity';

/**
 * Governorate returned to the dashboard and the pharmacy app.
 */
export class GovernorateResponse extends BaseModelResponse {
  @ApiProperty({ example: 'دمشق' })
  readonly name: string;
  @ApiProperty({ example: 3 })
  readonly pharmacyCount: number;
  constructor(governorate: GovernorateEntity) {
    super(governorate);
    this.name = governorate.name;
    this.pharmacyCount = governorate.pharmacyCount;
  }
}
