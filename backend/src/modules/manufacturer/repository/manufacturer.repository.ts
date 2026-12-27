import { TransactionContext } from '@/common/base/transaction-context';
import { CreateManufacturerRepoInput, UpdateManufacturerRepoInput, UpdateManufacturerStatusRepoInput } from '@/modules/manufacturer/defs/manufacturer-repository.defs';
import { ManufacturerEntity } from '@/modules/manufacturer/entity/manufacturer.entity';
import { ManufacturerStatus } from '@/modules/manufacturer/enum/manufacturer-status.enum';

/**
 * Manufacturer search applied before the page is cut.
 */
export interface ManufacturerSearchInput {
  readonly search?: string;
  readonly status?: ManufacturerStatus;
  readonly sortBy?: 'name' | 'productCount' | 'status';
  readonly sortDirection?: 'asc' | 'desc';
  readonly limit: number;
  readonly offset: number;
}

/**
 * Persistence contract for manufacturers.
 */
export abstract class ManufacturerRepository {
  /** Inserts one manufacturer. */
  abstract create(input: CreateManufacturerRepoInput, context?: TransactionContext): Promise<ManufacturerEntity>;
  /** Loads one manufacturer by id, or null when it is missing. */
  abstract findById(id: number): Promise<ManufacturerEntity | null>;
  /** Lists manufacturers that have not been removed. */
  abstract list(): Promise<ManufacturerEntity[]>;
  /** Returns one page of manufacturers matching the name and status, plus the full match count. */
  abstract search(input: ManufacturerSearchInput): Promise<{ readonly items: readonly ManufacturerEntity[]; readonly total: number }>;
  /** Updates the name and returns the manufacturer, or null when it is missing. */
  abstract update(input: UpdateManufacturerRepoInput, context?: TransactionContext): Promise<ManufacturerEntity | null>;
  /** Updates status and returns the manufacturer, or null when it is missing. */
  abstract updateStatus(input: UpdateManufacturerStatusRepoInput, context?: TransactionContext): Promise<ManufacturerEntity | null>;
  /** Counts products that still belong to this manufacturer. */
  abstract countLinkedProducts(manufacturerId: number, context?: TransactionContext): Promise<number>;
  /** Removes one manufacturer that has not been removed. Returns false when it is missing. */
  abstract delete(id: number, context?: TransactionContext): Promise<boolean>;
}
