import { GovernorateEntity } from '@/modules/location/entity/governorate.entity';

/**
 * Persistence contract for governorates.
 */
export abstract class GovernorateRepository {
  /** Inserts one governorate. */
  abstract create(name: string): Promise<GovernorateEntity>;
  /** Loads one governorate, or null when it is missing. */
  abstract findById(id: number): Promise<GovernorateEntity | null>;
  /** Lists every governorate ordered by name. */
  abstract list(): Promise<GovernorateEntity[]>;
  /** Renames a governorate. */
  abstract rename(input: { readonly id: number; readonly name: string }): Promise<GovernorateEntity | null>;
  /** Counts pharmacies that still point at the governorate, including removed profiles. */
  abstract countPharmacies(id: number): Promise<number>;
  /** Moves pharmacies onto the replacement area, deletes the old districts, then deletes the governorate. */
  abstract replaceAndDelete(input: { readonly id: number; readonly replacementGovernorateId: number; readonly replacementAreaId: number }): Promise<void>;
  /** Deletes a governorate and its districts when no pharmacy references it. */
  abstract deleteWithAreas(id: number): Promise<void>;
}
