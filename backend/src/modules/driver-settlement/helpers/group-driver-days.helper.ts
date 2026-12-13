import { InvoiceCurrency } from '@/modules/product/enum/invoice-currency.enum';
import { sumMoney } from '@/modules/product/helpers/syp-price.helper';

const DAMASCUS_TIME_ZONE = 'Asia/Damascus';

/**
 * One assigned order counted on the day it was delivered, or assigned.
 */
export interface DriverTrip {
  readonly orderId: number;
  readonly occurredAt: Date;
}

/**
 * Money the driver collected and has not handed over.
 */
export interface DriverDayCollection {
  readonly currency: InvoiceCurrency;
  readonly amount: string;
  readonly settled: boolean;
  readonly occurredAt: Date;
}

/**
 * Collected money still held on one day.
 */
export interface DriverDayAmount {
  readonly currency: InvoiceCurrency;
  readonly amount: string;
}

/**
 * Trips and leftover cash for one Damascus calendar day.
 */
export interface DriverDay {
  readonly day: string;
  readonly tripCount: number;
  readonly amounts: readonly DriverDayAmount[];
}

/**
 * Groups a driver's trips and unsettled collections by the Damascus calendar day.
 */
export function groupDriverDays(input: { readonly trips: readonly DriverTrip[]; readonly collections: readonly DriverDayCollection[] }): DriverDay[] {
  const tripCounts = countTrips(input.trips);
  const amounts = sumOpenCollections(input.collections);
  const days = [...new Set([...tripCounts.keys(), ...amounts.keys()])].sort((left, right) => right.localeCompare(left));
  return days.map((day) => ({ day, tripCount: tripCounts.get(day) ?? 0, amounts: amounts.get(day) ?? [] }));
}

function countTrips(trips: readonly DriverTrip[]): Map<string, number> {
  return trips.reduce((counts, trip) => addCount(counts, calendarDay(trip.occurredAt)), new Map<string, number>());
}

function addCount(counts: Map<string, number>, day: string): Map<string, number> {
  counts.set(day, (counts.get(day) ?? 0) + 1);
  return counts;
}

function sumOpenCollections(collections: readonly DriverDayCollection[]): Map<string, DriverDayAmount[]> {
  const open = collections.filter((collection) => !collection.settled);
  const grouped = new Map<string, Map<InvoiceCurrency, string[]>>();
  open.forEach((collection) => addAmount(grouped, collection));
  return new Map([...grouped.entries()].map(([day, currencies]) => [day, toAmounts(currencies)]));
}

function addAmount(grouped: Map<string, Map<InvoiceCurrency, string[]>>, collection: DriverDayCollection): void {
  const day = calendarDay(collection.occurredAt);
  const currencies = grouped.get(day) ?? new Map<InvoiceCurrency, string[]>();
  const amounts = currencies.get(collection.currency) ?? [];
  currencies.set(collection.currency, [...amounts, collection.amount]);
  grouped.set(day, currencies);
}

function toAmounts(currencies: Map<InvoiceCurrency, string[]>): DriverDayAmount[] {
  return [...currencies.entries()].map(([currency, amounts]) => ({ currency, amount: sumMoney(amounts) }));
}

function calendarDay(value: Date): string {
  return new Intl.DateTimeFormat('en-CA', { timeZone: DAMASCUS_TIME_ZONE, year: 'numeric', month: '2-digit', day: '2-digit' }).format(value);
}
