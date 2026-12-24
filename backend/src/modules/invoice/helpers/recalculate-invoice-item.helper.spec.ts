import { describe, expect, it } from '@jest/globals';
import { recalculateInvoiceItem } from '@/modules/invoice/helpers/recalculate-invoice-item.helper';

describe('recalculate invoice item', () => {
  it('keeps free units at zero when the line has no snapshotted offer', () => {
    const actual = recalculateInvoiceItem({ paidQuantity: 5, unitPrice: '15000.00', offerPaidUnits: null, offerFreeUnits: null });
    expect(actual).toEqual({ paidQuantity: 5, freeQuantity: 0, totalQuantity: 5, lineAmount: '75000.00' });
  });
  it('rebuilds free units from the snapshotted offer after the paid quantity changes', () => {
    const actual = recalculateInvoiceItem({ paidQuantity: 8, unitPrice: '15000.00', offerPaidUnits: 4, offerFreeUnits: 1 });
    expect(actual).toEqual({ paidQuantity: 8, freeQuantity: 2, totalQuantity: 10, lineAmount: '120000.00' });
  });
  it('drops leftover paid units that do not complete another offer set', () => {
    const actual = recalculateInvoiceItem({ paidQuantity: 7, unitPrice: '2.50', offerPaidUnits: 4, offerFreeUnits: 1 });
    expect(actual).toEqual({ paidQuantity: 7, freeQuantity: 1, totalQuantity: 8, lineAmount: '17.50' });
  });
});
