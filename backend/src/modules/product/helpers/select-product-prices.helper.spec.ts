import { describe, expect, it } from '@jest/globals';
import { InvalidStateException } from '@/common/exceptions/invalid-state.exception';
import { InvoiceCurrency } from '@/modules/product/enum/invoice-currency.enum';
import { selectProductPrices } from '@/modules/product/helpers/select-product-prices.helper';

describe('select product prices', () => {
  it('requires only the Syrian-pound pair when the invoice currency is the pound', () => {
    expect(selectProductPrices(choice({ invoiceCurrency: InvoiceCurrency.SYP, pharmacyPriceSyp: '15000', consumerPriceSyp: '20000' }))).toMatchObject({
      pharmacyPriceUsd: null,
      consumerPriceUsd: null,
      pharmacyPriceSyp: '15000',
      consumerPriceSyp: '20000',
      calculateSypFromRate: false,
    });
  });
  it('requires only the dollar pair when the invoice currency is the dollar', () => {
    expect(selectProductPrices(choice({ invoiceCurrency: InvoiceCurrency.USD, pharmacyPriceUsd: '2.50', consumerPriceUsd: '3.00' }))).toMatchObject({
      pharmacyPriceUsd: '2.50',
      consumerPriceUsd: '3.00',
      pharmacyPriceSyp: null,
      consumerPriceSyp: null,
    });
  });
  it('rejects a missing price for the selected invoice currency', () => {
    expect(() => selectProductPrices(choice({ invoiceCurrency: InvoiceCurrency.USD }))).toThrow(InvalidStateException);
    expect(readCode(() => selectProductPrices(choice({ invoiceCurrency: InvoiceCurrency.USD })))).toBe('USD_PRICE_REQUIRED');
    expect(readCode(() => selectProductPrices(choice({ invoiceCurrency: InvoiceCurrency.SYP })))).toBe('SYP_PRICE_REQUIRED');
  });
  it('calculates the Syrian-pound prices only after both dollar prices are present', () => {
    expect(readCode(() => selectProductPrices(choice({ calculateSypFromRate: true, usdToSyp: '15000' })))).toBe('USD_PRICE_REQUIRED');
    expect(selectProductPrices(choice({
      calculateSypFromRate: true,
      invoiceCurrency: InvoiceCurrency.SYP,
      pharmacyPriceUsd: '2',
      consumerPriceUsd: '3',
      usdToSyp: '15000',
    }))).toMatchObject({
      pharmacyPriceSyp: '30000.00',
      consumerPriceSyp: '45000.00',
      calculateSypFromRate: true,
    });
  });
});

function choice(input: Partial<Parameters<typeof selectProductPrices>[0]>): Parameters<typeof selectProductPrices>[0] {
  return {
    pharmacyPriceUsd: null,
    pharmacyPriceSyp: null,
    consumerPriceUsd: null,
    consumerPriceSyp: null,
    calculateSypFromRate: false,
    invoiceCurrency: InvoiceCurrency.SYP,
    usdToSyp: null,
    ...input,
  };
}

function readCode(execute: () => void): string {
  try {
    execute();
  } catch (error) {
    if (error instanceof InvalidStateException) {
      return error.code;
    }
    throw error;
  }
  return '';
}
