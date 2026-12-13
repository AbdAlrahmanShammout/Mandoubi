import { PaymentKind, Prisma } from '@prisma/client';
import { DriverLedgerFilter } from '@/modules/driver/enum/driver-ledger-filter.enum';

/**
 * Narrows a driver search to cash still held, or drivers who were never assigned a trip.
 */
export function buildDriverLedgerWhere(ledger?: DriverLedgerFilter): Prisma.DriverWhereInput {
  if (ledger === DriverLedgerFilter.HOLDS) {
    return {
      payments: {
        some: {
          kind: PaymentKind.DRIVER_COLLECTION,
          settlementLine: { is: null },
        },
      },
    };
  }
  if (ledger === DriverLedgerFilter.WITHOUT_TRIPS) {
    return { assignments: { none: {} } };
  }
  return {};
}
