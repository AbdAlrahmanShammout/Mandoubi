import { ProductCategory } from '@/modules/product/enum/product-category.enum';

/**
 * Floors written for one invoice category.
 */
export interface SaveOrderMinimumRepoInput {
  readonly category: ProductCategory;
  readonly minimumSyp: string;
  readonly minimumUsd: string;
}
