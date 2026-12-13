import { InvalidStateException } from '@/common/exceptions/invalid-state.exception';
import { ResolvedProductPrices } from '@/modules/product/defs/product-repository.defs';
import { InvoiceCurrency } from '@/modules/product/enum/invoice-currency.enum';
import { calculateSypPrice } from '@/modules/product/helpers/syp-price.helper';

interface PriceChoice {
  readonly pharmacyPriceUsd: string | null;
  readonly pharmacyPriceSyp: string | null;
  readonly consumerPriceUsd: string | null;
  readonly consumerPriceSyp: string | null;
  readonly calculateSypFromRate: boolean;
  readonly invoiceCurrency: InvoiceCurrency;
  readonly usdToSyp: string | null;
}

/**
 * Keeps the invoice-currency prices and leaves the other currency empty unless it was entered.
 * Calculating the Syrian pound from the rate requires both dollar prices.
 */
export function selectProductPrices(input: PriceChoice): ResolvedProductPrices {
  if (input.calculateSypFromRate) {
    if (!input.pharmacyPriceUsd || !input.consumerPriceUsd) {
      throw new InvalidStateException({ message: 'Enter the dollar prices before calculating the Syrian-pound prices', code: 'USD_PRICE_REQUIRED' });
    }
    if (!input.usdToSyp) {
      throw new InvalidStateException({ message: 'Set the exchange rate before calculating Syrian-pound prices', code: 'EXCHANGE_RATE_MISSING' });
    }
    return {
      pharmacyPriceUsd: input.pharmacyPriceUsd,
      consumerPriceUsd: input.consumerPriceUsd,
      pharmacyPriceSyp: calculateSypPrice(input.pharmacyPriceUsd, input.usdToSyp),
      consumerPriceSyp: calculateSypPrice(input.consumerPriceUsd, input.usdToSyp),
      calculateSypFromRate: true,
      invoiceCurrency: input.invoiceCurrency,
    };
  }
  if (input.invoiceCurrency === InvoiceCurrency.USD) {
    if (!input.pharmacyPriceUsd || !input.consumerPriceUsd) {
      throw new InvalidStateException({ message: 'The dollar prices are required for this invoice currency', code: 'USD_PRICE_REQUIRED' });
    }
  } else if (!input.pharmacyPriceSyp || !input.consumerPriceSyp) {
    throw new InvalidStateException({ message: 'The Syrian-pound prices are required for this invoice currency', code: 'SYP_PRICE_REQUIRED' });
  }
  return {
    pharmacyPriceUsd: input.pharmacyPriceUsd,
    consumerPriceUsd: input.consumerPriceUsd,
    pharmacyPriceSyp: input.pharmacyPriceSyp,
    consumerPriceSyp: input.consumerPriceSyp,
    calculateSypFromRate: false,
    invoiceCurrency: input.invoiceCurrency,
  };
}
