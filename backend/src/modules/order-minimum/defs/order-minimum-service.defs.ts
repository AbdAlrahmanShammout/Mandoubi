import { ProductCategory } from '@/modules/product/enum/product-category.enum';

/**
 * Floors an administrator sets for one invoice category.
 */
export interface ReplaceOrderMinimumItemInput {
  readonly category: ProductCategory;
  readonly minimumSyp: string;
  readonly minimumUsd: string;
}

/**
 * Replacement of every category floor.
 */
export interface ReplaceOrderMinimumInput {
  readonly items: readonly ReplaceOrderMinimumItemInput[];
}
