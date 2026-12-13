import { PreparedInvoice } from '@/modules/order/helpers/prepare-order-invoices.helper';
import { InvoiceCurrency } from '@/modules/product/enum/invoice-currency.enum';
import { moneyGreaterThan, sumMoney } from '@/modules/product/helpers/syp-price.helper';

/**
 * True when the Syrian-pound total is above its floor or the dollar total is above its floor.
 */
export function orderMeetsMinimum(input: { readonly sypTotal: string; readonly usdTotal: string; readonly minimumSyp: string; readonly minimumUsd: string }): boolean {
  return moneyGreaterThan(input.sypTotal, input.minimumSyp) || moneyGreaterThan(input.usdTotal, input.minimumUsd);
}

/**
 * Adds prepared line amounts by invoice currency. Free units are not part of the amount.
 */
export function sumPreparedTotals(invoices: readonly PreparedInvoice[]): { readonly sypTotal: string; readonly usdTotal: string } {
  const sypAmounts: string[] = [];
  const usdAmounts: string[] = [];
  for (const invoice of invoices) {
    for (const item of invoice.items) {
      if (item.currency === InvoiceCurrency.USD) {
        usdAmounts.push(item.lineAmount);
      } else {
        sypAmounts.push(item.lineAmount);
      }
    }
  }
  return { sypTotal: sumMoney(sypAmounts), usdTotal: sumMoney(usdAmounts) };
}
