import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { BaseModelResponse } from '@/common/base/base-model.response';
import { PharmacyEntity } from '@/modules/pharmacy/entity/pharmacy.entity';
import { PharmacyAccountActivity } from '@/modules/pharmacy/helpers/build-pharmacy-account-activity.helper';
import { PharmacyAccountActivityResponse } from '@/modules/pharmacy/dto/response/model/pharmacy-account-activity.response';
import { AccountStatus } from '@/modules/user/enum/account-status.enum';

/**
 * Pharmacy profile returned to the admin dashboard and the pharmacy app.
 */
export class PharmacyResponse extends BaseModelResponse {
  @ApiProperty({ example: 'صيدلية الشفاء' })
  readonly name: string;
  @ApiProperty({ example: 'أحمد علي' })
  readonly licenseHolderName: string;
  @ApiProperty({ example: '0999123456' })
  readonly mobileNumber: string;
  @ApiProperty({ example: 1 })
  readonly governorateId: number;
  @ApiProperty({ example: 'دمشق' })
  readonly governorateName: string;
  @ApiProperty({ example: 11 })
  readonly areaId: number;
  @ApiProperty({ example: 'المزة' })
  readonly areaName: string;
  @ApiProperty({ example: 'بناء الشام، طابق ٢، شارع بغداد' })
  readonly addressDetail: string;
  @ApiProperty({ example: 'دمشق، المزة، بناء الشام، طابق ٢، شارع بغداد' })
  readonly address: string;
  @ApiProperty({ example: 'الرخصة غير واضحة', nullable: true })
  readonly rejectionReason: string | null;
  @ApiProperty({ enum: AccountStatus, example: AccountStatus.PENDING })
  readonly status: AccountStatus;
  @ApiPropertyOptional({ type: PharmacyAccountActivityResponse })
  readonly account?: PharmacyAccountActivityResponse;
  constructor(pharmacy: PharmacyEntity, account?: PharmacyAccountActivity) {
    super(pharmacy);
    this.name = pharmacy.name;
    this.licenseHolderName = pharmacy.licenseHolderName;
    this.mobileNumber = pharmacy.mobileNumber;
    this.governorateId = pharmacy.governorateId;
    this.governorateName = pharmacy.governorateName;
    this.areaId = pharmacy.areaId;
    this.areaName = pharmacy.areaName;
    this.addressDetail = pharmacy.addressDetail;
    this.address = pharmacy.address;
    this.rejectionReason = pharmacy.rejectionReason;
    this.status = pharmacy.status;
    this.account = account === undefined ? undefined : new PharmacyAccountActivityResponse(account);
  }
}
