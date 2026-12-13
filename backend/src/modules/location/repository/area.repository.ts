import { AreaEntity } from '@/modules/location/entity/area.entity';

/**
 * Persistence contract for districts.
 */
export abstract class AreaRepository {
  /** Inserts one district under a governorate. */
  abstract create(input: { readonly governorateId: number; readonly name: string }): Promise<AreaEntity>;
  /** Loads one district, or null when it is missing. */
  abstract findById(id: number): Promise<AreaEntity | null>;
  /** Lists every district, optionally limited to one governorate. */
  abstract list(governorateId?: number): Promise<AreaEntity[]>;
  /** Renames a district. */
  abstract rename(input: { readonly id: number; readonly name: string }): Promise<AreaEntity | null>;
  /** Counts pharmacies that still point at the district, including removed profiles. */
  abstract countPharmacies(id: number): Promise<number>;
  /** Moves every pharmacy on this district onto the replacement, then deletes the district. */
  abstract replaceAndDelete(input: { readonly id: number; readonly replacementAreaId: number; readonly replacementGovernorateId: number }): Promise<void>;
  /** Deletes a district that no pharmacy references. */
  abstract delete(id: number): Promise<void>;
}
