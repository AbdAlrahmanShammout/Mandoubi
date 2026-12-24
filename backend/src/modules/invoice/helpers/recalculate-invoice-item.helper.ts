import { multiplyMoney } from '@/modules/product/helpers/syp-price.helper';

/**
 * Snapshotted offer and price used to rebuild a line after a quantity change.
 */
export interface RecalculateInvoiceItemInput {
  readonly paidQuantity: number;
  readonly unitPrice: string;
  readonly offerPaidUnits: number | null;
  readonly offerFreeUnits: number | null;
}

/**
 * Quantities and line amount after the paid quantity changes.
 */
export interface RecalculatedInvoiceItem {
  readonly paidQuantity: number;
  readonly freeQuantity: number;
  readonly totalQuantity: number;
  readonly lineAmount: string;
}

/**
 * Rebuilds free quantity and the line amount from the offer captured at submission.
 */
export function recalculateInvoiceItem(input: RecalculateInvoiceItemInput): RecalculatedInvoiceItem {
  const freeQuantity = calculateFreeQuantity(input.paidQuantity, input.offerPaidUnits, input.offerFreeUnits);
  return {
    paidQuantity: input.paidQuantity,
    freeQuantity,
    totalQuantity: input.paidQuantity + freeQuantity,
    lineAmount: multiplyMoney(input.unitPrice, input.paidQuantity),
  };
}

function calculateFreeQuantity(paidQuantity: number, offerPaidUnits: number | null, offerFreeUnits: number | null): number {
  if (offerPaidUnits === null || offerFreeUnits === null || offerPaidUnits < 1) {
    return 0;
  }
  return Math.floor(paidQuantity / offerPaidUnits) * offerFreeUnits;
}
