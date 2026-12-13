import type { ReactElement } from 'react';
import { searchDrivers, searchPharmacies } from '@/api/admin-api-client';
import type { DriverLedgerFilter, PharmacyLedgerFilter } from '@/api/api-types';
import { AccountDirectory } from '@/accounts/account-directory';
import { toDriverChoice, toPharmacyChoice } from '@/accounts/party-field';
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
            const page = await searchPharmacies({ search: input.search, limit: input.limit, offset: input.offset, ledger: toPharmacyLedger(input.ledger) });
            return { total: page.total, items: page.items.map((pharmacy) => toPharmacyChoice(pharmacy)) };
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
            const page = await searchDrivers({ search: input.search, limit: input.limit, offset: input.offset, ledger: toDriverLedger(input.ledger) });
            return { total: page.total, items: page.items.map((driver) => toDriverChoice(driver)) };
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
