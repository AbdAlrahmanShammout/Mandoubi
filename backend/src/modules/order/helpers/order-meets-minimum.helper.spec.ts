import { describe, expect, it } from '@jest/globals';
import { OrderMinimumEntity } from '@/modules/order-minimum/entity/order-minimum.entity';
import { invoicesMeetMinimum, orderMeetsMinimum } from '@/modules/order/helpers/order-meets-minimum.helper';
import { PreparedInvoice } from '@/modules/order/helpers/prepare-order-invoices.helper';
import { InvoiceCurrency } from '@/modules/product/enum/invoice-currency.enum';
import { ProductCategory } from '@/modules/product/enum/product-category.enum';

describe('order meets minimum', () => {
  it('accepts an order when either currency total is above its floor', () => {
    expect(orderMeetsMinimum({ sypTotal: '150000.00', usdTotal: '0.00', minimumSyp: '100000.00', minimumUsd: '10.00' })).toBe(true);
    expect(orderMeetsMinimum({ sypTotal: '1000.00', usdTotal: '15.00', minimumSyp: '100000.00', minimumUsd: '10.00' })).toBe(true);
  });
  it('rejects an order that only meets a floor exactly or stays under both', () => {
    expect(orderMeetsMinimum({ sypTotal: '100000.00', usdTotal: '10.00', minimumSyp: '100000.00', minimumUsd: '10.00' })).toBe(false);
    expect(orderMeetsMinimum({ sypTotal: '50000.00', usdTotal: '5.00', minimumSyp: '100000.00', minimumUsd: '10.00' })).toBe(false);
  });
  it('treats a zero floor as any positive amount in that currency', () => {
    expect(orderMeetsMinimum({ sypTotal: '1.00', usdTotal: '0.00', minimumSyp: '0.00', minimumUsd: '0.00' })).toBe(true);
    expect(orderMeetsMinimum({ sypTotal: '0.00', usdTotal: '0.00', minimumSyp: '0.00', minimumUsd: '0.00' })).toBe(false);
  });
});

describe('invoices meet minimum', () => {
  it('accepts an order only when every invoice clears its own category floors', () => {
    const invoices = [invoice(ProductCategory.NATIONAL_MEDICINE, InvoiceCurrency.SYP, '150000.00'), invoice(ProductCategory.FOREIGN_MEDICINE, InvoiceCurrency.USD, '20.00')];
    const minimums = [floors(ProductCategory.NATIONAL_MEDICINE, '100000.00', '10.00'), floors(ProductCategory.FOREIGN_MEDICINE, '100000.00', '10.00'), floors(ProductCategory.ACCESSORY, '50000.00', '5.00')];
    expect(invoicesMeetMinimum({ invoices, minimums })).toBe(true);
  });
  it('rejects an order when one invoice stays under its category floors', () => {
    const invoices = [invoice(ProductCategory.NATIONAL_MEDICINE, InvoiceCurrency.SYP, '150000.00'), invoice(ProductCategory.ACCESSORY, InvoiceCurrency.SYP, '1000.00')];
    const minimums = [floors(ProductCategory.NATIONAL_MEDICINE, '100000.00', '10.00'), floors(ProductCategory.FOREIGN_MEDICINE, '0.00', '0.00'), floors(ProductCategory.ACCESSORY, '50000.00', '5.00')];
    expect(invoicesMeetMinimum({ invoices, minimums })).toBe(false);
  });
});

function floors(category: ProductCategory, minimumSyp: string, minimumUsd: string): OrderMinimumEntity {
  return new OrderMinimumEntity({ category, minimumSyp, minimumUsd, updatedAt: null });
}

function invoice(category: ProductCategory, currency: InvoiceCurrency, lineAmount: string): PreparedInvoice {
  return {
    category,
    items: [
      {
        productId: 1,
        productName: 'Item',
        barcode: '1',
        paidQuantity: 1,
        freeQuantity: 0,
        totalQuantity: 1,
        unitPrice: lineAmount,
        consumerUnitPrice: lineAmount,
        currency,
        lineAmount,
        primaryWarehouseId: 1,
        offerPaidUnits: null,
        offerFreeUnits: null,
      },
    ],
  };
}
