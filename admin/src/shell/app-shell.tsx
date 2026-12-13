import { useEffect, useState, type ReactElement, type ReactNode } from 'react';
import { NavLink, useLocation, useNavigate } from 'react-router-dom';
import { countUnreadNotifications } from '@/api/admin-api-client';
import { useAdmin } from '@/auth/auth-provider';
import { Brand } from '@/components/brand';
import { useConfirm } from '@/components/confirm-dialog';
import { Icon } from '@/components/icon';

interface NavItem {
  readonly icon: string;
  readonly label: string;
  readonly to: string;
}

interface NavGroup {
  readonly label: string;
  readonly items: readonly NavItem[];
}

const NAV_GROUPS: readonly NavGroup[] = [
  {
    label: 'التشغيل',
    items: [
      { icon: 'home', label: 'الرئيسية', to: '/' },
      { icon: 'orders', label: 'الطلبات', to: '/orders' },
      { icon: 'bell', label: 'الإشعارات', to: '/notifications' },
    ],
  },
  {
    label: 'الكتالوج',
    items: [
      { icon: 'products', label: 'المنتجات', to: '/products' },
      { icon: 'warehouse', label: 'المستودعات', to: '/warehouses' },
      { icon: 'factory', label: 'الشركات المصنعة', to: '/manufacturers' },
    ],
  },
  {
    label: 'التوزيع',
    items: [
      { icon: 'pharmacy', label: 'الصيدليات', to: '/pharmacies' },
      { icon: 'drivers', label: 'السائقون', to: '/drivers' },
    ],
  },
  {
    label: 'المالية',
    items: [
      { icon: 'accounts', label: 'الحسابات', to: '/accounts' },
      { icon: 'reports', label: 'التقارير', to: '/reports' },
    ],
  },
  {
    label: 'النظام',
    items: [{ icon: 'settings', label: 'الإعدادات', to: '/settings/exchange-rate' }],
  },
];

/**
 * Persistent operations-direction frame: navigation, current administrator, and sign-out.
 */
export function AppShell({ children }: { readonly children: ReactNode }): ReactElement {
  const { admin, signOut } = useAdmin();
  const confirm = useConfirm();
  const navigate = useNavigate();
  const location = useLocation();
  const [unreadCount, setUnreadCount] = useState(0);
  useEffect(() => {
    const loadUnread = (): void => {
      void countUnreadNotifications()
        .then((result) => setUnreadCount(result.count))
        .catch(() => setUnreadCount(0));
    };
    loadUnread();
    window.addEventListener('admin-notifications-changed', loadUnread);
    return () => window.removeEventListener('admin-notifications-changed', loadUnread);
  }, [location.pathname]);
  const signOutAdmin = (): void => {
    void confirm({
      title: 'تسجيل الخروج من لوحة الإدارة؟',
      body: 'ستنتهي الجلسة الحالية، ولن يعيد زر الرجوع فتح لوحة الإدارة.',
      confirmLabel: 'تأكيد تسجيل الخروج',
      danger: true,
    }).then(async (accepted) => {
      if (!accepted) {
        return;
      }
      await signOut();
      window.history.replaceState(null, '', '/sign-in');
      navigate('/sign-in', { replace: true });
    });
  };
  return (
    <div className="admin-app" dir="rtl">
      <div className="shell shell-ops">
        <aside className="side-nav side-ops">
          <Brand />
          <nav aria-label="أقسام لوحة الإدارة">
            {NAV_GROUPS.map((group) => (
              <div key={group.label} className="nav-group">
                <span className="nav-group-label">{group.label}</span>
                {group.items.map((item) => (
                  <NavLink key={item.to} to={item.to} end={item.to === '/'} className={({ isActive }) => (isActive || isNavActive(item.to, location.pathname) ? 'active' : '')}>
                    <Icon name={item.icon} />
                    <em>{item.label}</em>
                    {item.to === '/notifications' && unreadCount > 0 && <b>{unreadCount}</b>}
                  </NavLink>
                ))}
              </div>
            ))}
          </nav>
          <div className="admin-chip">
            <span className="avatar">
              <Icon name="user" />
            </span>
            <span>
              <b>{admin?.mobileNumber}</b>
              <small>مدير</small>
            </span>
            <Icon name="chevron" size={14} />
          </div>
          <button type="button" className="signout" onClick={signOutAdmin}>
            تسجيل الخروج
          </button>
        </aside>
        <main className="shell-main catalog-page">{children}</main>
      </div>
    </div>
  );
}

function isNavActive(path: string, pathname: string): boolean {
  return path.startsWith('/settings') && pathname.startsWith('/settings');
}
