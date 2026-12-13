import { PaymentKind } from '@prisma/client';
import { describe, expect, it } from '@jest/globals';
import { DriverLedgerFilter } from '@/modules/driver/enum/driver-ledger-filter.enum';
import { buildDriverLedgerWhere } from '@/modules/driver/helpers/driver-ledger-where.helper';

describe('build driver ledger where', () => {
  it('keeps drivers who collected cash that was not handed over', () => {
    expect(buildDriverLedgerWhere(DriverLedgerFilter.HOLDS)).toEqual({
      payments: {
        some: {
          kind: PaymentKind.DRIVER_COLLECTION,
          settlementLine: { is: null },
        },
      },
    });
  });
  it('keeps drivers who were never assigned a trip', () => {
    expect(buildDriverLedgerWhere(DriverLedgerFilter.WITHOUT_TRIPS)).toEqual({ assignments: { none: {} } });
  });
  it('leaves an unfiltered search unchanged', () => {
    expect(buildDriverLedgerWhere()).toEqual({});
  });
});
