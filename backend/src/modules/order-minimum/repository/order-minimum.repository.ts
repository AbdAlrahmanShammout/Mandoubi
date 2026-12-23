import { SaveOrderMinimumRepoInput } from '@/modules/order-minimum/defs/order-minimum-repository.defs';
import { OrderMinimumEntity } from '@/modules/order-minimum/entity/order-minimum.entity';

/**
 * Persistence contract for the category invoice minimums.
 */
export abstract class OrderMinimumRepository {
  /** Loads every saved category minimum. */
  abstract findAll(): Promise<OrderMinimumEntity[]>;
  /** Inserts or replaces every category minimum. */
  abstract saveAll(items: readonly SaveOrderMinimumRepoInput[]): Promise<OrderMinimumEntity[]>;
}
