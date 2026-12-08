import type { ReactElement } from 'react';
import { searchDrivers, searchPharmacies } from '@/api/admin-api-client';
import { AccountDirectory } from '@/accounts/account-directory';
import { toDriverChoice, toPharmacyChoice } from '@/accounts/party-field';
import { CatalogPage } from '@/shell/catalog-page';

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
          actionLabel="فتح الكشف"
          to={(id) => `/accounts/pharmacies/${id}`}
          load={async (input) => {
            const page = await searchPharmacies(input);
            return { total: page.total, items: page.items.map((pharmacy) => toPharmacyChoice(pharmacy)) };
          }}
        />
        <AccountDirectory
          kind="drivers"
          title="تسليم سائق"
          hint="التسليم يغطي تحصيلات كاملة، ويسجّل الخادم وقت التسليم."
          placeholder="الاسم أو رقم الموبايل"
          emptyLabel="لا يوجد سائقون."
          actionLabel="فتح الموقف"
          to={(id) => `/accounts/drivers/${id}`}
          load={async (input) => {
            const page = await searchDrivers(input);
            return { total: page.total, items: page.items.map((driver) => toDriverChoice(driver)) };
          }}
        />
      </div>
    </CatalogPage>
  );
}
