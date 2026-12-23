import { z } from 'zod';
import { ProductCategory } from '@/modules/product/enum/product-category.enum';

/**
 * Construction shape of one category minimum.
 */
export const OrderMinimumZodSchema = z.object({
  category: z.nativeEnum(ProductCategory),
  minimumSyp: z.string(),
  minimumUsd: z.string(),
  updatedAt: z.date().nullable(),
});

export type OrderMinimumZodType = z.infer<typeof OrderMinimumZodSchema>;
