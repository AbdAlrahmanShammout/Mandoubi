import { InvoiceStatus } from '@/modules/invoice/enum/invoice-status.enum';
import { MoneyTotal } from '@/modules/invoice/helpers/invoice-totals.helper';
import { deriveOrderStatus } from '@/modules/order/helpers/derive-order-status.helper';
import { OrderStatus } from '@/modules/order/enum/order-status.enum';
import { InvoiceCurrency } from '@/modules/product/enum/invoice-currency.enum';
import { subtractMoney, sumMoney } from '@/modules/product/helpers/syp-price.helper';

const ACCOUNT_CURRENCIES = [InvoiceCurrency.SYP, InvoiceCurrency.USD] as const;
const STATUS_ORDER: readonly OrderStatus[] = [
  OrderStatus.PENDING,
  OrderStatus.REJECTED,
  OrderStatus.READY,
  OrderStatus.ASSIGNED,
  OrderStatus.INCOMPLETE,
  OrderStatus.COMPLETED,
];

/**
 * One order reduced to the facts that decide its status.
 */
export interface PharmacyOrderSource {
  readonly pharmacyId: number;
  readonly hasAssignment: boolean;
  readonly invoiceStatuses: readonly InvoiceStatus[];
}

/**
 * One stored amount belonging to a pharmacy.
 */
export interface PharmacyMoneySource {
  readonly pharmacyId: number;
  readonly currency: InvoiceCurrency;
  readonly amount: string;
}

/**
 * How many orders of one derived status a pharmacy has.
 */
export interface OrderStatusCount {
  readonly status: OrderStatus;
  readonly count: number;
}

/**
 * Order counts and both-currency balances for one pharmacy account card.
 */
export interface PharmacyAccountActivity {
  readonly orderCount: number;
  readonly ordersByStatus: readonly OrderStatusCount[];
  readonly drawn: readonly MoneyTotal[];
  readonly outstanding: readonly MoneyTotal[];
}

interface BuildPharmacyAccountActivityInput {
  readonly pharmacyIds: readonly number[];
  readonly orders: readonly PharmacyOrderSource[];
  readonly charges: readonly PharmacyMoneySource[];
  readonly payments: readonly PharmacyMoneySource[];
}

/**
 * Counts derived order statuses and the drawn and unpaid totals for each pharmacy.
 */
export function buildPharmacyAccountActivity(input: BuildPharmacyAccountActivityInput): ReadonlyMap<number, PharmacyAccountActivity> {
  const orders = groupByPharmacy(input.orders);
  const charges = groupMoney(input.charges);
  const payments = groupMoney(input.payments);
  return new Map(input.pharmacyIds.map((pharmacyId) => [pharmacyId, toActivity(orders.get(pharmacyId) ?? [], charges.get(pharmacyId), payments.get(pharmacyId))]));
}

function toActivity(orders: readonly PharmacyOrderSource[], charges: ReadonlyMap<InvoiceCurrency, string[]> | undefined, payments: ReadonlyMap<InvoiceCurrency, string[]> | undefined): PharmacyAccountActivity {
  const counts = countStatuses(orders);
  return {
    orderCount: orders.length,
    ordersByStatus: STATUS_ORDER.filter((status) => (counts.get(status) ?? 0) > 0).map((status) => ({ status, count: counts.get(status) ?? 0 })),
    drawn: bothCurrencies(charges),
    outstanding: outstandingTotals(charges, payments),
  };
}

function countStatuses(orders: readonly PharmacyOrderSource[]): Map<OrderStatus, number> {
  return orders.reduce((counts, order) => addStatus(counts, deriveOrderStatus(order.invoiceStatuses, order.hasAssignment)), new Map<OrderStatus, number>());
}

function addStatus(counts: Map<OrderStatus, number>, status: OrderStatus): Map<OrderStatus, number> {
  counts.set(status, (counts.get(status) ?? 0) + 1);
  return counts;
}

function outstandingTotals(charges: ReadonlyMap<InvoiceCurrency, string[]> | undefined, payments: ReadonlyMap<InvoiceCurrency, string[]> | undefined): MoneyAmountList {
  return ACCOUNT_CURRENCIES.map((currency) => ({
    currency,
    amount: subtractMoney(sumMoney(charges?.get(currency) ?? []), sumMoney(payments?.get(currency) ?? [])),
  }));
}

type MoneyAmountList = readonly MoneyTotal[];

function bothCurrencies(amounts: ReadonlyMap<InvoiceCurrency, string[]> | undefined): MoneyAmountList {
  return ACCOUNT_CURRENCIES.map((currency) => ({ currency, amount: sumMoney(amounts?.get(currency) ?? []) }));
}

function groupByPharmacy(orders: readonly PharmacyOrderSource[]): Map<number, PharmacyOrderSource[]> {
  return orders.reduce((grouped, order) => appendOrder(grouped, order), new Map<number, PharmacyOrderSource[]>());
}

function appendOrder(grouped: Map<number, PharmacyOrderSource[]>, order: PharmacyOrderSource): Map<number, PharmacyOrderSource[]> {
  const current = grouped.get(order.pharmacyId) ?? [];
  grouped.set(order.pharmacyId, [...current, order]);
  return grouped;
}

function groupMoney(rows: readonly PharmacyMoneySource[]): Map<number, Map<InvoiceCurrency, string[]>> {
  return rows.reduce((grouped, row) => appendMoney(grouped, row), new Map<number, Map<InvoiceCurrency, string[]>>());
}

function appendMoney(grouped: Map<number, Map<InvoiceCurrency, string[]>>, row: PharmacyMoneySource): Map<number, Map<InvoiceCurrency, string[]>> {
  const currencies = grouped.get(row.pharmacyId) ?? new Map<InvoiceCurrency, string[]>();
  const amounts = currencies.get(row.currency) ?? [];
  currencies.set(row.currency, [...amounts, row.amount]);
  grouped.set(row.pharmacyId, currencies);
  return grouped;
}
