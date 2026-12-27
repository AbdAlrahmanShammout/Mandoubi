import { z } from 'zod';
import { BaseZodSchema } from '@/common/base/base.zod';
import { InvoiceCurrency } from '@/modules/product/enum/invoice-currency.enum';
import { ProductCategory } from '@/modules/product/enum/product-category.enum';
import { ProductAvailability } from '@/modules/product/enum/product-availability.enum';
import { ProductStatus } from '@/modules/product/enum/product-status.enum';

/**
 * Construction shape of a product. Stock and the manufacturer are attached after construction.
 */
export const ProductZodSchema = BaseZodSchema.extend({
  name: z.string(),
  barcode: z.string(),
  manufacturerId: z.number(),
  activeIngredient: z.string(),
  description: z.string(),
  imageUrl: z.string().nullable(),
  minimumOrderQuantity: z.number(),
  maximumOrderQuantity: z.number(),
  lowQuantityThreshold: z.number(),
  pharmacyPriceUsd: z.string().nullable(),
  pharmacyPriceSyp: z.string().nullable(),
  consumerPriceUsd: z.string().nullable(),
  consumerPriceSyp: z.string().nullable(),
  calculateSypFromRate: z.boolean(),
  invoiceCurrency: z.nativeEnum(InvoiceCurrency),
  category: z.nativeEnum(ProductCategory),
  offerActive: z.boolean(),
  offerPaidUnits: z.number().nullable(),
  offerFreeUnits: z.number().nullable(),
  offerStartsAt: z.date().nullable(),
  offerEndsAt: z.date().nullable(),
  availability: z.nativeEnum(ProductAvailability),
  status: z.nativeEnum(ProductStatus),
});

export type ProductZodType = z.infer<typeof ProductZodSchema>;
