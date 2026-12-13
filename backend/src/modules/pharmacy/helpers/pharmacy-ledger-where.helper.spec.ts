import { InvoiceStatus } from '@prisma/client';
import { describe, expect, it } from '@jest/globals';
import { PharmacyLedgerFilter } from '@/modules/pharmacy/enum/pharmacy-ledger-filter.enum';
import { buildPharmacyLedgerWhere } from '@/modules/pharmacy/helpers/pharmacy-ledger-where.helper';

describe('build pharmacy ledger where', () => {
  it('keeps pharmacies with a delivered invoice that has no payment allocation', () => {
    expect(buildPharmacyLedgerWhere(PharmacyLedgerFilter.OWES)).toEqual({
      orders: {
        some: {
          invoices: {
            some: {
              status: { in: [InvoiceStatus.DELIVERED_PAID, InvoiceStatus.DELIVERED_UNPAID] },
              allocations: { none: {} },
            },
          },
        },
      },
    });
  });
  it('keeps pharmacies that have no orders', () => {
    expect(buildPharmacyLedgerWhere(PharmacyLedgerFilter.WITHOUT_ORDERS)).toEqual({ orders: { none: {} } });
  });
  it('leaves an unfiltered search unchanged', () => {
    expect(buildPharmacyLedgerWhere()).toEqual({});
  });
});
