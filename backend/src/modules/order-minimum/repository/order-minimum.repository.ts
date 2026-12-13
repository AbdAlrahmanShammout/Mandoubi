import { OrderMinimumEntity } from '@/modules/order-minimum/entity/order-minimum.entity';

/**
 * Persistence contract for the single order minimum.
 */
export abstract class OrderMinimumRepository {
  /** Loads the saved minimum, or null when an administrator has not set one. */
  abstract findCurrent(): Promise<OrderMinimumEntity | null>;
  /** Inserts or replaces the single minimum. */
  abstract save(input: { readonly minimumSyp: string; readonly minimumUsd: string }): Promise<OrderMinimumEntity>;
}
