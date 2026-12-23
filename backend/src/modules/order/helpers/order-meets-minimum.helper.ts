import { OrderMinimumEntity } from '@/modules/order-minimum/entity/order-minimum.entity';
import { PreparedInvoice } from '@/modules/order/helpers/prepare-order-invoices.helper';
import { InvoiceCurrency } from '@/modules/product/enum/invoice-currency.enum';
import { ProductCategory } from '@/modules/product/enum/product-category.enum';
import { moneyGreaterThan, sumMoney } from '@/modules/product/helpers/syp-price.helper';

const OPEN_FLOOR = '0.00';

/**
 * True when the Syrian-pound total is above its floor or the dollar total is above its floor.
 */
export function orderMeetsMinimum(input: { readonly sypTotal: string; readonly usdTotal: string; readonly minimumSyp: string; readonly minimumUsd: string }): boolean {
  return moneyGreaterThan(input.sypTotal, input.minimumSyp) || moneyGreaterThan(input.usdTotal, input.minimumUsd);
}

/**
 * True when every prepared invoice clears the floors of its own category.
 */
export function invoicesMeetMinimum(input: { readonly invoices: readonly PreparedInvoice[]; readonly minimums: readonly OrderMinimumEntity[] }): boolean {
  return input.invoices.every((invoice) => invoiceMeetsMinimum(invoice, input.minimums));
}

/**
 * Adds prepared line amounts by invoice currency. Free units are not part of the amount.
 */
export function sumPreparedTotals(invoices: readonly PreparedInvoice[]): { readonly sypTotal: string; readonly usdTotal: string } {
  const sypAmounts: string[] = [];
  const usdAmounts: string[] = [];
  for (const invoice of invoices) {
    collectAmounts(invoice, sypAmounts, usdAmounts);
  }
  return { sypTotal: sumMoney(sypAmounts), usdTotal: sumMoney(usdAmounts) };
}

function invoiceMeetsMinimum(invoice: PreparedInvoice, minimums: readonly OrderMinimumEntity[]): boolean {
  const totals = sumPreparedTotals([invoice]);
  const floors = readFloors(minimums, invoice.category);
  return orderMeetsMinimum({ sypTotal: totals.sypTotal, usdTotal: totals.usdTotal, minimumSyp: floors.minimumSyp, minimumUsd: floors.minimumUsd });
}

function readFloors(minimums: readonly OrderMinimumEntity[], category: ProductCategory): { readonly minimumSyp: string; readonly minimumUsd: string } {
  const match = minimums.find((item) => item.category === category);
  return { minimumSyp: match?.minimumSyp ?? OPEN_FLOOR, minimumUsd: match?.minimumUsd ?? OPEN_FLOOR };
}

function collectAmounts(invoice: PreparedInvoice, sypAmounts: string[], usdAmounts: string[]): void {
  for (const item of invoice.items) {
    if (item.currency === InvoiceCurrency.USD) {
      usdAmounts.push(item.lineAmount);
    } else {
      sypAmounts.push(item.lineAmount);
    }
  }
}
