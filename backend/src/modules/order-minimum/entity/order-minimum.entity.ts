import { OrderMinimumZodType } from '@/modules/order-minimum/zod/order-minimum.zod';
import { ProductCategory } from '@/modules/product/enum/product-category.enum';

/**
 * Minimum value of one category invoice. The invoice may be sent when either currency is above its floor.
 */
export class OrderMinimumEntity {
  category!: ProductCategory;
  minimumSyp!: string;
  minimumUsd!: string;
  updatedAt!: Date | null;
  constructor(data: OrderMinimumZodType) {
    Object.assign(this, data);
  }
}
