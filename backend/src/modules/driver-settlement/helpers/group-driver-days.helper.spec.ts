import { describe, expect, it } from '@jest/globals';
import { InvoiceCurrency } from '@/modules/product/enum/invoice-currency.enum';
import { groupDriverDays } from '@/modules/driver-settlement/helpers/group-driver-days.helper';

describe('group driver days', () => {
  it('counts trips on the Damascus day and keeps only unsettled money', () => {
    const days = groupDriverDays({
      trips: [
        { orderId: 1, occurredAt: new Date('2026-06-01T10:00:00.000Z') },
        { orderId: 2, occurredAt: new Date('2026-06-01T18:00:00.000Z') },
        { orderId: 3, occurredAt: new Date('2026-06-01T21:30:00.000Z') },
      ],
      collections: [
        { currency: InvoiceCurrency.SYP, amount: '30000.00', settled: false, occurredAt: new Date('2026-06-01T18:00:00.000Z') },
        { currency: InvoiceCurrency.USD, amount: '8.50', settled: true, occurredAt: new Date('2026-06-01T18:00:00.000Z') },
      ],
    });
    expect(days).toEqual([
      { day: '2026-06-02', tripCount: 1, amounts: [] },
      { day: '2026-06-01', tripCount: 2, amounts: [{ currency: InvoiceCurrency.SYP, amount: '30000.00' }] },
    ]);
  });
});
