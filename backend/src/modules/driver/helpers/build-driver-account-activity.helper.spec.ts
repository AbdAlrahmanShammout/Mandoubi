import { describe, expect, it } from '@jest/globals';
import { buildDriverAccountActivity } from '@/modules/driver/helpers/build-driver-account-activity.helper';
import { InvoiceCurrency } from '@/modules/product/enum/invoice-currency.enum';

describe('build driver account activity', () => {
  it('counts trips and splits handed-over cash from cash still held', () => {
    const activity = buildDriverAccountActivity({
      driverIds: [3, 8],
      trips: [{ driverId: 3, tripCount: 4 }],
      collected: [
        { driverId: 3, currency: InvoiceCurrency.SYP, amount: '80000.00' },
        { driverId: 3, currency: InvoiceCurrency.USD, amount: '25.00' },
      ],
      handedOver: [
        { driverId: 3, currency: InvoiceCurrency.SYP, amount: '50000.00' },
      ],
    });
    expect(activity.get(3)).toEqual({
      tripCount: 4,
      handedOver: [
        { currency: InvoiceCurrency.SYP, amount: '50000.00' },
        { currency: InvoiceCurrency.USD, amount: '0.00' },
      ],
      held: [
        { currency: InvoiceCurrency.SYP, amount: '30000.00' },
        { currency: InvoiceCurrency.USD, amount: '25.00' },
      ],
    });
    expect(activity.get(8)?.tripCount).toBe(0);
    expect(activity.get(8)?.held).toEqual([
      { currency: InvoiceCurrency.SYP, amount: '0.00' },
      { currency: InvoiceCurrency.USD, amount: '0.00' },
    ]);
  });
});
