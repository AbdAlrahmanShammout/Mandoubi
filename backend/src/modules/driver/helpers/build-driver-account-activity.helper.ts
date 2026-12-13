import { MoneyTotal } from '@/modules/invoice/helpers/invoice-totals.helper';
import { InvoiceCurrency } from '@/modules/product/enum/invoice-currency.enum';
import { subtractMoney, sumMoney } from '@/modules/product/helpers/syp-price.helper';

const ACCOUNT_CURRENCIES = [InvoiceCurrency.SYP, InvoiceCurrency.USD] as const;

/**
 * How many orders were assigned to one driver.
 */
export interface DriverTripSource {
  readonly driverId: number;
  readonly tripCount: number;
}

/**
 * One collected or handed-over amount.
 */
export interface DriverMoneySource {
  readonly driverId: number;
  readonly currency: InvoiceCurrency;
  readonly amount: string;
}

/**
 * Trip count and both-currency handover totals for one driver account card.
 */
export interface DriverAccountActivity {
  readonly tripCount: number;
  readonly handedOver: readonly MoneyTotal[];
  readonly held: readonly MoneyTotal[];
}

interface BuildDriverAccountActivityInput {
  readonly driverIds: readonly number[];
  readonly trips: readonly DriverTripSource[];
  readonly collected: readonly DriverMoneySource[];
  readonly handedOver: readonly DriverMoneySource[];
}

/**
 * Counts trips and the amounts handed over or still held for each driver.
 */
export function buildDriverAccountActivity(input: BuildDriverAccountActivityInput): ReadonlyMap<number, DriverAccountActivity> {
  const trips = new Map(input.trips.map((trip) => [trip.driverId, trip.tripCount]));
  const collected = groupMoney(input.collected);
  const handedOver = groupMoney(input.handedOver);
  return new Map(input.driverIds.map((driverId) => [driverId, toActivity(trips.get(driverId) ?? 0, collected.get(driverId), handedOver.get(driverId))]));
}

function toActivity(tripCount: number, collected: ReadonlyMap<InvoiceCurrency, string[]> | undefined, handedOver: ReadonlyMap<InvoiceCurrency, string[]> | undefined): DriverAccountActivity {
  return {
    tripCount,
    handedOver: bothCurrencies(handedOver),
    held: heldTotals(collected, handedOver),
  };
}

function heldTotals(collected: ReadonlyMap<InvoiceCurrency, string[]> | undefined, handedOver: ReadonlyMap<InvoiceCurrency, string[]> | undefined): readonly MoneyTotal[] {
  return ACCOUNT_CURRENCIES.map((currency) => ({
    currency,
    amount: subtractMoney(sumMoney(collected?.get(currency) ?? []), sumMoney(handedOver?.get(currency) ?? [])),
  }));
}

function bothCurrencies(amounts: ReadonlyMap<InvoiceCurrency, string[]> | undefined): readonly MoneyTotal[] {
  return ACCOUNT_CURRENCIES.map((currency) => ({ currency, amount: sumMoney(amounts?.get(currency) ?? []) }));
}

function groupMoney(rows: readonly DriverMoneySource[]): Map<number, Map<InvoiceCurrency, string[]>> {
  return rows.reduce((grouped, row) => appendMoney(grouped, row), new Map<number, Map<InvoiceCurrency, string[]>>());
}

function appendMoney(grouped: Map<number, Map<InvoiceCurrency, string[]>>, row: DriverMoneySource): Map<number, Map<InvoiceCurrency, string[]>> {
  const currencies = grouped.get(row.driverId) ?? new Map<InvoiceCurrency, string[]>();
  const amounts = currencies.get(row.currency) ?? [];
  currencies.set(row.currency, [...amounts, row.amount]);
  grouped.set(row.driverId, currencies);
  return grouped;
}
