import type { ReactElement } from 'react';
import { Navigate, Outlet, Route, Routes } from 'react-router-dom';
import { RequireSession } from '@/auth/require-session';
import { SignInPage } from '@/auth/sign-in-page';
import { ExchangeRatePage } from '@/catalog/exchange-rate-page';
import { ManufacturerFormPage } from '@/catalog/manufacturer-form-page';
import { ManufacturerListPage } from '@/catalog/manufacturer-list-page';
import { ProductFormPage } from '@/catalog/product-form-page';
import { ProductListPage } from '@/catalog/product-list-page';
import { WarehouseFormPage } from '@/catalog/warehouse-form-page';
import { WarehouseListPage } from '@/catalog/warehouse-list-page';
import { DriverFormPage } from '@/drivers/driver-form-page';
import { DriverListPage } from '@/drivers/driver-list-page';
import { PharmacyFormPage } from '@/pharmacies/pharmacy-form-page';
import { PharmacyListPage } from '@/pharmacies/pharmacy-list-page';
import { AdminsPage } from '@/settings/admins-page';
import { AreasPage } from '@/settings/areas-page';
import { GovernoratesPage } from '@/settings/governorates-page';
import { OrderMinimumPage } from '@/settings/order-minimum-page';
import { AppShell } from '@/shell/app-shell';
import { HomePage } from '@/shell/home-page';
import { SettingsLayout } from '@/shell/settings-layout';
import { AccountsPage } from '@/accounts/accounts-page';
import { DriverSettlementPage } from '@/accounts/driver-settlement-page';
import { PharmacyStatementPage } from '@/accounts/pharmacy-statement-page';
import { OrderDetailPage } from '@/orders/order-detail-page';
import { OrderListPage } from '@/orders/order-list-page';
import { DebtReportPage } from '@/reports/debt-report-page';
import { DriverReportPage } from '@/reports/driver-report-page';
import { ProductReportPage } from '@/reports/product-report-page';
import { ReportsPage } from '@/reports/reports-page';
import { SalesReportPage } from '@/reports/sales-report-page';
import { NotificationListPage } from '@/notifications/notification-list-page';

/**
 * Admin dashboard routes. Every authenticated call stays on the admin audience.
 */
export function AppRoutes(): ReactElement {
  return (
    <Routes>
      <Route path="/sign-in" element={<SignInPage />} />
      <Route element={<SignedInShell />}>
        <Route index element={<HomePage />} />
        <Route path="products" element={<ProductListPage />} />
        <Route path="products/new" element={<ProductFormPage />} />
        <Route path="products/:productId" element={<ProductFormPage />} />
        <Route path="warehouses" element={<WarehouseListPage />} />
        <Route path="warehouses/new" element={<WarehouseFormPage />} />
        <Route path="warehouses/:warehouseId" element={<WarehouseFormPage />} />
        <Route path="manufacturers" element={<ManufacturerListPage />} />
        <Route path="manufacturers/new" element={<ManufacturerFormPage />} />
        <Route path="manufacturers/:manufacturerId" element={<ManufacturerFormPage />} />
        <Route path="pharmacies" element={<PharmacyListPage />} />
        <Route path="pharmacies/new" element={<PharmacyFormPage />} />
        <Route path="pharmacies/:pharmacyId" element={<PharmacyFormPage />} />
        <Route path="drivers" element={<DriverListPage />} />
        <Route path="drivers/new" element={<DriverFormPage />} />
        <Route path="drivers/:driverId" element={<DriverFormPage />} />
        <Route path="settings" element={<SettingsLayout />}>
          <Route index element={<Navigate to="exchange-rate" replace />} />
          <Route path="exchange-rate" element={<ExchangeRatePage />} />
          <Route path="order-minimum" element={<OrderMinimumPage />} />
          <Route path="governorates" element={<GovernoratesPage />} />
          <Route path="areas" element={<AreasPage />} />
          <Route path="admins" element={<AdminsPage />} />
        </Route>
        <Route path="orders" element={<OrderListPage />} />
        <Route path="orders/:orderId" element={<OrderDetailPage />} />
        <Route path="orders/:orderId/invoices/:invoiceId" element={<OrderDetailPage />} />
        <Route path="accounts" element={<AccountsPage />} />
        <Route path="accounts/pharmacies/:pharmacyId" element={<PharmacyStatementPage />} />
        <Route path="accounts/drivers/:driverId" element={<DriverSettlementPage />} />
        <Route path="reports" element={<ReportsPage />} />
        <Route path="reports/sales" element={<SalesReportPage />} />
        <Route path="reports/products" element={<ProductReportPage />} />
        <Route path="reports/debts" element={<DebtReportPage />} />
        <Route path="reports/drivers" element={<DriverReportPage />} />
        <Route path="notifications" element={<NotificationListPage />} />
        <Route path="*" element={<Navigate to="/" replace />} />
      </Route>
    </Routes>
  );
}

function SignedInShell(): ReactElement {
  return (
    <RequireSession>
      <AppShell>
        <Outlet />
      </AppShell>
    </RequireSession>
  );
}
