import { InvoiceStatus, Prisma } from '@prisma/client';
import { PharmacyLedgerFilter } from '@/modules/pharmacy/enum/pharmacy-ledger-filter.enum';

const DELIVERED_INVOICE_STATUSES = [InvoiceStatus.DELIVERED_PAID, InvoiceStatus.DELIVERED_UNPAID] as const;

/**
 * Narrows a pharmacy search to accounts that still owe, or have never ordered.
 */
export function buildPharmacyLedgerWhere(ledger?: PharmacyLedgerFilter): Prisma.PharmacyWhereInput {
  if (ledger === PharmacyLedgerFilter.OWES) {
    return {
      orders: {
        some: {
          invoices: {
            some: {
              status: { in: [...DELIVERED_INVOICE_STATUSES] },
              allocations: { none: {} },
            },
          },
        },
      },
    };
  }
  if (ledger === PharmacyLedgerFilter.WITHOUT_ORDERS) {
    return { orders: { none: {} } };
  }
  return {};
}
