import { describe, expect, it } from '@jest/globals';
import { InvoiceStatus } from '@/modules/invoice/enum/invoice-status.enum';
import { buildPharmacyAccountActivity } from '@/modules/pharmacy/helpers/build-pharmacy-account-activity.helper';
import { OrderStatus } from '@/modules/order/enum/order-status.enum';
import { InvoiceCurrency } from '@/modules/product/enum/invoice-currency.enum';

describe('build pharmacy account activity', () => {
  it('counts derived order statuses and keeps drawn and unpaid amounts in both currencies', () => {
    const activity = buildPharmacyAccountActivity({
      pharmacyIds: [4, 9],
      orders: [
        { pharmacyId: 4, hasAssignment: false, invoiceStatuses: [InvoiceStatus.PENDING] },
        { pharmacyId: 4, hasAssignment: true, invoiceStatuses: [InvoiceStatus.DELIVERED_PAID] },
        { pharmacyId: 4, hasAssignment: false, invoiceStatuses: [InvoiceStatus.REJECTED] },
      ],
      charges: [
        { pharmacyId: 4, currency: InvoiceCurrency.SYP, amount: '100000.00' },
        { pharmacyId: 4, currency: InvoiceCurrency.SYP, amount: '20000.00' },
        { pharmacyId: 4, currency: InvoiceCurrency.USD, amount: '15.00' },
      ],
      payments: [
        { pharmacyId: 4, currency: InvoiceCurrency.SYP, amount: '20000.00' },
      ],
    });
    expect(activity.get(4)).toEqual({
      orderCount: 3,
      ordersByStatus: [
        { status: OrderStatus.PENDING, count: 1 },
        { status: OrderStatus.REJECTED, count: 1 },
        { status: OrderStatus.COMPLETED, count: 1 },
      ],
      drawn: [
        { currency: InvoiceCurrency.SYP, amount: '120000.00' },
        { currency: InvoiceCurrency.USD, amount: '15.00' },
      ],
      outstanding: [
        { currency: InvoiceCurrency.SYP, amount: '100000.00' },
        { currency: InvoiceCurrency.USD, amount: '15.00' },
      ],
    });
    expect(activity.get(9)).toEqual({
      orderCount: 0,
      ordersByStatus: [],
      drawn: [
        { currency: InvoiceCurrency.SYP, amount: '0.00' },
        { currency: InvoiceCurrency.USD, amount: '0.00' },
      ],
      outstanding: [
        { currency: InvoiceCurrency.SYP, amount: '0.00' },
        { currency: InvoiceCurrency.USD, amount: '0.00' },
      ],
    });
  });
});
