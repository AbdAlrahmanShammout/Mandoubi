import { AccountStatus } from '@/modules/user/enum/account-status.enum';
import { composePharmacyAddress } from '@/modules/pharmacy/helpers/compose-pharmacy-address.helper';
import { PharmacyEntity } from '@/modules/pharmacy/entity/pharmacy.entity';
import { PharmacyType } from '@/modules/pharmacy/types/pharmacy-details-schema.type';

/**
 * Maps a pharmacy row to the domain entity.
 */
export class PharmacyMapper {
  /**
   * Copies the persistence payload into a pharmacy entity.
   */
  static toEntity(payload: PharmacyType): PharmacyEntity {
    const governorateName = payload.governorate?.name ?? '';
    const areaName = payload.area?.name ?? '';
    return new PharmacyEntity({
      id: payload.id,
      name: payload.name,
      licenseHolderName: payload.licenseHolderName,
      mobileNumber: payload.mobileNumber,
      governorateId: payload.governorateId,
      governorateName,
      areaId: payload.areaId,
      areaName,
      addressDetail: payload.addressDetail,
      address: composePharmacyAddress({ governorateName, areaName, addressDetail: payload.addressDetail }),
      rejectionReason: payload.rejectionReason,
      status: payload.status as AccountStatus,
      createdAt: payload.createdAt,
      updatedAt: payload.updatedAt,
      deletedAt: payload.deletedAt,
    });
  }
}
