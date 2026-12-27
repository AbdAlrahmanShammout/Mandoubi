import { BaseEntity } from '@/common/base/base.entity';
import { ManufacturerEntity } from '@/modules/manufacturer/entity/manufacturer.entity';
import { InvoiceCurrency } from '@/modules/product/enum/invoice-currency.enum';
import { ProductCategory } from '@/modules/product/enum/product-category.enum';
import { ProductAvailability } from '@/modules/product/enum/product-availability.enum';
import { ProductStatus } from '@/modules/product/enum/product-status.enum';
import type { ProductStockEntity } from '@/modules/product/entity/product-stock.entity';
import { ProductZodType } from '@/modules/product/zod/product.zod';

/**
 * Catalog product. Quantities live on stock rows, not as copies of this product.
 */
export class ProductEntity extends BaseEntity {
  name!: string;
  barcode!: string;
  manufacturerId!: number;
  activeIngredient!: string;
  description!: string;
  imageUrl!: string | null;
  minimumOrderQuantity!: number;
  maximumOrderQuantity!: number;
  lowQuantityThreshold!: number;
  pharmacyPriceUsd!: string | null;
  pharmacyPriceSyp!: string | null;
  consumerPriceUsd!: string | null;
  consumerPriceSyp!: string | null;
  calculateSypFromRate!: boolean;
  invoiceCurrency!: InvoiceCurrency;
  category!: ProductCategory;
  offerActive!: boolean;
  offerPaidUnits!: number | null;
  offerFreeUnits!: number | null;
  offerStartsAt!: Date | null;
  offerEndsAt!: Date | null;
  availability!: ProductAvailability;
  status!: ProductStatus;
  manufacturer?: ManufacturerEntity;
  stocks?: ProductStockEntity[];
  constructor(data: ProductZodType) {
    super();
    Object.assign(this, data);
  }
}
