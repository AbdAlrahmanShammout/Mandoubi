import type { ReactElement } from 'react';
import { NavLink, Outlet } from 'react-router-dom';

const SETTINGS_TABS = [
  { to: '/settings/exchange-rate', label: 'سعر الصرف' },
  { to: '/settings/order-minimum', label: 'حد الطلب' },
  { to: '/settings/governorates', label: 'المحافظات' },
  { to: '/settings/areas', label: 'المناطق' },
  { to: '/settings/admins', label: 'حسابات الإدارة' },
] as const;

/**
 * Settings pages share one tab row. Exchange rate stays first.
 */
export function SettingsLayout(): ReactElement {
  return (
    <div className="settings-layout">
      <nav className="settings-tabs" aria-label="إعدادات المنصة">
        {SETTINGS_TABS.map((tab) => (
          <NavLink key={tab.to} to={tab.to} className={({ isActive }) => (isActive ? 'active' : undefined)}>
            {tab.label}
          </NavLink>
        ))}
      </nav>
      <Outlet />
    </div>
  );
}
