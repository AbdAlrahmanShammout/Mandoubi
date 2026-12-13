import { z } from 'zod';

/**
 * Construction shape of the minimum order value.
 */
export const OrderMinimumZodSchema = z.object({
  minimumSyp: z.string(),
  minimumUsd: z.string(),
  updatedAt: z.date().nullable(),
});

export type OrderMinimumZodType = z.infer<typeof OrderMinimumZodSchema>;
