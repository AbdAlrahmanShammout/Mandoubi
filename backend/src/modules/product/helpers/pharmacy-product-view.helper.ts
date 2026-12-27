import { InternalException } from '@/common/exceptions/internal.exception';
import { ProductEntity } from '@/modules/product/entity/product.entity';
import { InvoiceCurrency } from '@/modules/product/enum/invoice-currency.enum';
import { ProductAvailability } from '@/modules/product/enum/product-availability.enum';
import { ProductCategory } from '@/modules/product/enum/product-category.enum';
import { ProductStatus } from '@/modules/product/enum/product-status.enum';

/**
 * Product fields the pharmacy app is allowed to see.
 */
export interface PharmacyProductView {
  readonly name: string;
  readonly barcode: string;
  readonly manufacturerName: string;
  readonly activeIngredient: string;
  readonly description: string;
  readonly imageUrl: string | null;
  readonly category: ProductCategory;
  readonly availability: ProductAvailability;
  readonly status: ProductStatus;
  readonly invoiceCurrency: InvoiceCurrency;
  readonly pharmacyUnitPrice: string;
  readonly consumerUnitPrice: string;
  readonly minimumOrderQuantity: number;
  readonly maximumOrderQuantity: number;
  readonly availableQuantity: number;
  readonly limitedQuantity: boolean;
  readonly offerActive: boolean;
  readonly offerPaidUnits: number | null;
  readonly offerFreeUnits: number | null;
  readonly offerStartsAt: Date | null;
  readonly offerEndsAt: Date | null;
}

/**
 * Projects one product onto the pharmacy catalog. Prices follow the invoice currency, and quantity is the primary warehouse only.
 */
export function toPharmacyProductView(product: ProductEntity): PharmacyProductView {
  if (!product.manufacturer) {
    throw new InternalException('The product manufacturer was not loaded');
  }
  const availableQuantity = readPharmacyAvailableQuantity(product);
  const usesUsd = product.invoiceCurrency === InvoiceCurrency.USD;
  const pharmacyUnitPrice = usesUsd ? product.pharmacyPriceUsd : product.pharmacyPriceSyp;
  const consumerUnitPrice = usesUsd ? product.consumerPriceUsd : product.consumerPriceSyp;
  if (pharmacyUnitPrice === null || consumerUnitPrice === null) {
    throw new InternalException('The invoice currency price is missing');
  }
  return {
    name: product.name,
    barcode: product.barcode,
    manufacturerName: product.manufacturer.name,
    activeIngredient: product.activeIngredient,
    description: product.description,
    imageUrl: product.imageUrl,
    category: product.category,
    availability: product.availability,
    status: product.status,
    invoiceCurrency: product.invoiceCurrency,
    pharmacyUnitPrice,
    consumerUnitPrice,
    minimumOrderQuantity: product.minimumOrderQuantity,
    maximumOrderQuantity: product.maximumOrderQuantity,
    availableQuantity,
    limitedQuantity: availableQuantity <= product.lowQuantityThreshold,
    offerActive: product.offerActive,
    offerPaidUnits: product.offerPaidUnits,
    offerFreeUnits: product.offerFreeUnits,
    offerStartsAt: product.offerStartsAt,
    offerEndsAt: product.offerEndsAt,
  };
}

/**
 * Primary-warehouse quantity still free to order. Missing stock counts as zero.
 */
export function readPharmacyAvailableQuantity(product: ProductEntity): number {
  const primary = product.stocks?.find((stock) => stock.isPrimary);
  if (!primary) {
    return 0;
  }
  return Math.max(primary.quantity - primary.reservedQuantity, 0);
}
