import { BaseEntity } from '@/common/base/base.entity';

/**
 * A district that belongs to one governorate.
 */
export class AreaEntity extends BaseEntity {
  name!: string;
  governorateId!: number;
  governorateName!: string;
  pharmacyCount!: number;
  constructor(data: {
    id: number;
    name: string;
    governorateId: number;
    governorateName: string;
    pharmacyCount: number;
    createdAt: Date;
    updatedAt: Date;
  }) {
    super();
    this.id = data.id;
    this.name = data.name;
    this.governorateId = data.governorateId;
    this.governorateName = data.governorateName;
    this.pharmacyCount = data.pharmacyCount;
    this.createdAt = data.createdAt;
    this.updatedAt = data.updatedAt;
    this.deletedAt = null;
  }
}
