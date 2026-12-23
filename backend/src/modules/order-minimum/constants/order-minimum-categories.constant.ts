import { ProductCategory } from '@/modules/product/enum/product-category.enum';

/** Invoice categories that each keep their own minimum. */
export const ORDER_MINIMUM_CATEGORIES: readonly ProductCategory[] = [ProductCategory.NATIONAL_MEDICINE, ProductCategory.FOREIGN_MEDICINE, ProductCategory.ACCESSORY];
