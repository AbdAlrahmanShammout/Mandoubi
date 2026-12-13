import type { ReactElement } from 'react';
import { searchDrivers, searchPharmacies } from '@/api/admin-api-client';
import type { AccountMoneyTotal, DriverLedgerFilter, DriverRecord, PharmacyAccountActivity, PharmacyLedgerFilter, PharmacyRecord } from '@/api/api-types';
import { AccountDirectory, type AccountRow } from '@/accounts/account-directory';
import { formatGroupedDecimal, formatSypAmount } from '@/format/format-value';
import { orderStatusLabel } from '@/orders/order-labels';
import { CatalogPage } from '@/shell/catalog-page';

const PHARMACY_FILTERS = [
  { value: 'OWES', label: 'مستحقات', emptyLabel: 'لا توجد صيدليات بمستحقات.' },
  { value: 'WITHOUT_ORDERS', label: 'بدون طلبات', emptyLabel: 'لا توجد صيدليات بدون طلبات.' },
] as const;

const DRIVER_FILTERS = [
  { value: 'HOLDS', label: 'عهدة', emptyLabel: 'لا يوجد سائقون بعهدة.' },
  { value: 'WITHOUT_TRIPS', label: 'بدون رحلات', emptyLabel: 'لا يوجد سائقون بدون رحلات.' },
] as const;

/**
 * Pharmacy receipts and driver handovers, opened by name, mobile, or address.
 */
export function AccountsPage(): ReactElement {
  return (
    <CatalogPage crumb="الحسابات" title="الحسابات" description="ابحث بالاسم أو رقم الموبايل أو العنوان، ثم افتح الحساب.">
      <div className="accounts-entry">
        <AccountDirectory
          kind="pharmacies"
          title="كشف صيدلية وإيصال"
          hint="الإيصال يغطي فواتير كاملة سُلّمت ولم تُحصَّل."
          placeholder="الاسم، الموبايل، أو العنوان"
          emptyLabel="لا توجد صيدليات."
          filters={PHARMACY_FILTERS}
          actionLabel="فتح الكشف"
          to={(id) => `/accounts/pharmacies/${id}`}
          load={async (input) => {
            const page = await searchPharmacies({ search: input.search, limit: input.limit, offset: input.offset, ledger: toPharmacyLedger(input.ledger), activity: true });
            return { total: page.total, items: page.items.map((pharmacy) => toPharmacyRow(pharmacy)) };
          }}
        />
        <AccountDirectory
          kind="drivers"
          title="تسليم سائق"
          hint="التسليم يغطي تحصيلات كاملة، ويسجّل الخادم وقت التسليم."
          placeholder="الاسم أو رقم الموبايل"
          emptyLabel="لا يوجد سائقون."
          filters={DRIVER_FILTERS}
          actionLabel="فتح الموقف"
          to={(id) => `/accounts/drivers/${id}`}
          load={async (input) => {
            const page = await searchDrivers({ search: input.search, limit: input.limit, offset: input.offset, ledger: toDriverLedger(input.ledger), activity: true });
            return { total: page.total, items: page.items.map((driver) => toDriverRow(driver)) };
          }}
        />
      </div>
    </CatalogPage>
  );
}

function toPharmacyLedger(value: string): PharmacyLedgerFilter | undefined {
  if (value === 'OWES' || value === 'WITHOUT_ORDERS') {
    return value;
  }
  return undefined;
}

function toDriverLedger(value: string): DriverLedgerFilter | undefined {
  if (value === 'HOLDS' || value === 'WITHOUT_TRIPS') {
    return value;
  }
  return undefined;
}

function toPharmacyRow(pharmacy: PharmacyRecord): AccountRow {
  return {
    id: pharmacy.id,
    name: pharmacy.name,
    mobileNumber: pharmacy.mobileNumber,
    detail: pharmacy.address,
    status: pharmacy.status,
    countLabel: countLabel(pharmacy.account?.orderCount ?? 0, 'طلب', 'طلبان', 'طلبات'),
    breakdown: (pharmacy.account?.ordersByStatus ?? []).map((row) => ({ label: orderStatusLabel(row.status)[0], count: row.count })),
    lines: pharmacyLines(pharmacy.account),
  };
}

function toDriverRow(driver: DriverRecord): AccountRow {
  return {
    id: driver.id,
    name: driver.name,
    mobileNumber: driver.mobileNumber,
    detail: '',
    status: driver.status,
    countLabel: countLabel(driver.account?.tripCount ?? 0, 'رحلة', 'رحلتان', 'رحلات'),
    breakdown: [],
    lines: driverLines(driver.account),
  };
}

function pharmacyLines(account: PharmacyAccountActivity | undefined): AccountRow['lines'] {
  return [
    { label: 'سحب', text: formatMoneyPair(account?.drawn ?? []) },
    { label: 'متبقي', text: formatMoneyPair(account?.outstanding ?? []) },
  ];
}

function driverLines(account: DriverRecord['account']): AccountRow['lines'] {
  return [
    { label: 'مسلّم', text: formatMoneyPair(account?.handedOver ?? []) },
    { label: 'عهدة', text: formatMoneyPair(account?.held ?? []) },
  ];
}

function countLabel(count: number, one: string, two: string, many: string): string {
  if (count === 1) {
    return `1 ${one}`;
  }
  if (count === 2) {
    return `2 ${two}`;
  }
  return `${count} ${many}`;
}

function formatMoneyPair(totals: readonly AccountMoneyTotal[]): string {
  if (totals.length === 0) {
    return '—';
  }
  return totals.map((total) => formatAccountMoney(total)).join(' • ');
}

function formatAccountMoney(total: AccountMoneyTotal): string {
  const text = total.currency === 'SYP' ? formatSypAmount(total.amount) : formatGroupedDecimal(total.amount);
  return `${text} ${total.currency === 'USD' ? 'USD' : 'ل.س'}`;
}
