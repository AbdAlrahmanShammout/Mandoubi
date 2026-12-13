import { BaseEntity } from '@/common/base/base.entity';

/**
 * A Syrian governorate a pharmacy address can select.
 */
export class GovernorateEntity extends BaseEntity {
  name!: string;
  pharmacyCount!: number;
  constructor(data: { id: number; name: string; pharmacyCount: number; createdAt: Date; updatedAt: Date }) {
    super();
    this.id = data.id;
    this.name = data.name;
    this.pharmacyCount = data.pharmacyCount;
    this.createdAt = data.createdAt;
    this.updatedAt = data.updatedAt;
    this.deletedAt = null;
  }
}
