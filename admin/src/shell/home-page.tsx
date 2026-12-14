import { useEffect, useState, type ReactElement } from 'react';
import { Link } from 'react-router-dom';
import type { OrderRecord } from '@/api/api-types';
import { countUnreadNotifications, searchOrders, searchPharmacies } from '@/api/admin-api-client';
import { DetailParts } from '@/components/detail-parts';
import { Icon } from '@/components/icon';
import { formatDate } from '@/format/format-value';

interface HomeSnapshot {
  readonly reviewCount: number;
  readonly readyCount: number;
  readonly pharmacyRequestCount: number;
  readonly unreadCount: number;
  readonly nextOrder: OrderRecord | null;
}

interface HomeKpi {
  readonly label: string;
  readonly value: number;
  readonly to: string;
  readonly icon: string;
}

/**
 * Signed-in landing. Counts come from the list totals, not invented figures.
 */
export function HomePage(): ReactElement {
  const [snapshot, setSnapshot] = useState<HomeSnapshot>({ reviewCount: 0, readyCount: 0, pharmacyRequestCount: 0, unreadCount: 0, nextOrder: null });
  useEffect(() => {
    const emptyPage = { items: [], total: 0, limit: 1, offset: 0 };
    void Promise.all([
      searchOrders({ status: 'PENDING', limit: 1, offset: 0 }).catch(() => emptyPage),
      searchOrders({ status: 'READY', limit: 1, offset: 0 }).catch(() => emptyPage),
      searchOrders({ limit: 1, offset: 0 }).catch(() => emptyPage),
      searchPharmacies({ status: 'PENDING', limit: 1, offset: 0 }).catch(() => emptyPage),
      countUnreadNotifications().catch(() => ({ count: 0 })),
    ]).then(([pending, ready, newest, pharmacies, unread]) => {
      setSnapshot({
        reviewCount: pending.total,
        readyCount: ready.total,
        pharmacyRequestCount: pharmacies.total,
        unreadCount: unread.count,
        nextOrder: newest.items[0] ?? null,
      });
    });
  }, []);
  return (
    <>
      <header className="catalog-header">
        <div>
          <small>مساحة العمل / الرئيسية</small>
          <h4>الرئيسية</h4>
          <p>ما يحتاج انتباه المسؤول الآن.</p>
        </div>
      </header>
      <div className="shell-welcome">
        <div>
          <span>{formatDate(new Date())}</span>
          <h5>{readGreeting()}</h5>
          <p>
            لديك <b>{snapshot.reviewCount === 1 ? 'طلب واحد' : `${snapshot.reviewCount} طلبات`}</b> بانتظار المراجعة و
            <b> {snapshot.unreadCount} إشعارات</b> غير مقروءة.
          </p>
        </div>
        <div className="next-task">
          <span>التالي في قائمة العمل</span>
          {snapshot.nextOrder ? (
            <>
              <b>#{snapshot.nextOrder.id}</b>
              <small>
                <DetailParts>
                  <span>{snapshot.nextOrder.pharmacyName}</span>
                  <span>{invoiceCountLabel(snapshot.nextOrder.invoiceCount)}</span>
                </DetailParts>
              </small>
              <Link to={`/orders/${snapshot.nextOrder.id}`}>
                فتح الطلب <Icon name="arrow" size={14} />
              </Link>
            </>
          ) : (
            <>
              <b>المنتجات</b>
              <small>لا توجد طلبات حتى الآن</small>
              <Link to="/products/new">
                إضافة منتج <Icon name="arrow" size={14} />
              </Link>
            </>
          )}
        </div>
      </div>
      <section className="home-kpis" aria-label="مؤشرات الأداء">
        {readHomeKpis(snapshot).map((kpi) => (
          <Link key={kpi.label} className="home-kpi" to={kpi.to}>
            <span><Icon name={kpi.icon} size={16} />{kpi.label}</span>
            <b>{kpi.value}</b>
          </Link>
        ))}
      </section>
      <div className="shell-hint">
        <span>
          <Icon name="products" /> الكتالوج
        </span>
        <p>راجع الطلبات والحسابات والتقارير من القائمة.</p>
      </div>
    </>
  );
}

function readHomeKpis(snapshot: HomeSnapshot): readonly HomeKpi[] {
  return [
    { label: 'طلبات للمراجعة', value: snapshot.reviewCount, to: '/orders', icon: 'orders' },
    { label: 'جاهزة للإسناد', value: snapshot.readyCount, to: '/orders', icon: 'check' },
    { label: 'طلبات الصيدليات', value: snapshot.pharmacyRequestCount, to: '/pharmacies', icon: 'pharmacy' },
    { label: 'إشعارات غير مقروءة', value: snapshot.unreadCount, to: '/notifications', icon: 'bell' },
  ];
}

function invoiceCountLabel(count: number): string {
  if (count === 1) {
    return 'فاتورة واحدة';
  }
  return `${count} فواتير`;
}

function readGreeting(): string {
  const hour = new Date().getHours();
  if (hour < 12) {
    return 'صباح الخير';
  }
  return 'مساء الخير';
}
