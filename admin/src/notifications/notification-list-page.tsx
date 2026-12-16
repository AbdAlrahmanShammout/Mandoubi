import { useState, type ReactElement } from 'react';
import { useNavigate } from 'react-router-dom';
import { getInvoice, markAllNotificationsRead, markNotificationRead, searchNotifications } from '@/api/admin-api-client';
import { describeAdminError } from '@/api/admin-api-error';
import type { NotificationKind, NotificationReadFilter, NotificationRecord } from '@/api/api-types';
import { DEFAULT_PAGE_SIZE, Pagination } from '@/catalog/list-controls';
import { SortHeader, type ColumnSort } from '@/catalog/sort-header';
import { PageBanner, useLoad } from '@/catalog/page-state';
import { Badge } from '@/components/badge';
import { Icon } from '@/components/icon';
import { SegmentedFilter } from '@/components/segmented-filter';
import { formatDateTime } from '@/format/format-value';
import { notificationKindLabel, notificationKindOptions } from '@/notifications/notification-labels';
import { CatalogPage } from '@/shell/catalog-page';

const READ_OPTIONS: readonly (readonly [string, string])[] = [
  ['ALL', 'كل الحالات'],
  ['UNREAD', 'غير مقروء'],
  ['READ', 'مقروء'],
];

/**
 * Admin inbox. Filters and paging happen on the server.
 */
export function NotificationListPage(): ReactElement {
  const navigate = useNavigate();
  const [kind, setKind] = useState('ALL');
  const [read, setRead] = useState('ALL');
  const [page, setPage] = useState(1);
  const [pageSize, setPageSize] = useState(DEFAULT_PAGE_SIZE);
  const [sort, setSort] = useState<ColumnSort | null>(null);
  const [actionError, setActionError] = useState('');
  const offset = (page - 1) * pageSize;
  const changeSort = (next: ColumnSort): void => {
    setSort(next);
    setPage(1);
  };
  const { data, errorMessage, isLoading, reload } = useLoad(
    `notifications-${kind}-${read}-${offset}-${pageSize}-${sort?.sortBy ?? ''}-${sort?.sortDirection ?? ''}`,
    () => searchNotifications({
      kind: kind === 'ALL' ? undefined : kind as NotificationKind,
      read: read === 'ALL' ? undefined : read as NotificationReadFilter,
      sortBy: sort?.sortBy,
      sortDirection: sort?.sortDirection,
      limit: pageSize,
      offset,
    }),
    describeAdminError,
  );
  const notifications = data?.items ?? [];
  const total = data?.total ?? 0;
  const openNotification = (notification: NotificationRecord): void => {
    setActionError('');
    void openInboxItem(notification)
      .then((destination) => {
        window.dispatchEvent(new Event('admin-notifications-changed'));
        if (destination) {
          navigate(destination);
          return;
        }
        reload();
      })
      .catch((error: unknown) => setActionError(describeAdminError(error)));
  };
  const markAll = (): void => {
    setActionError('');
    void markAllNotificationsRead()
      .then(() => {
        window.dispatchEvent(new Event('admin-notifications-changed'));
        reload();
      })
      .catch((error: unknown) => setActionError(describeAdminError(error)));
  };
  return (
    <CatalogPage crumb="الإشعارات" title="الإشعارات" description="رسائل الإدارة عن الطلبات الجديدة وتحديثات التوصيل.">
      <PageBanner message={errorMessage || actionError} onRetry={reload} />
      <div className="catalog-tools">
        <SegmentedFilter label="النوع" value={kind} options={notificationKindOptions()} onChange={(value) => { setKind(value); setPage(1); }} />
        <SegmentedFilter label="القراءة" value={read} options={READ_OPTIONS} onChange={(value) => { setRead(value); setPage(1); }} />
        <button type="button" className="ds-btn" onClick={markAll}>تعليم الكل كمقروء</button>
      </div>
      <div className="catalog-table-card">
        <table className="orders-table">
          <thead>
            <tr>
              <SortHeader label="الإشعار" column="title" sort={sort} onSort={changeSort} />
              <SortHeader label="النوع" column="kind" sort={sort} onSort={changeSort} />
              <SortHeader label="الوقت" column="createdAt" sort={sort} onSort={changeSort} firstDirection="desc" />
              <SortHeader label="الحالة" column="read" sort={sort} onSort={changeSort} align="center" />
              <th className="cell-center">فتح</th>
            </tr>
          </thead>
          <tbody>
            {notifications.map((notification) => (
              <NotificationRow key={notification.id} notification={notification} onOpen={() => openNotification(notification)} />
            ))}
          </tbody>
        </table>
        {!isLoading && notifications.length === 0 && (
          <div className="ds-empty">
            <b>لا توجد إشعارات</b>
            <p>ستظهر هنا الطلبات الجديدة وتحديثات التوصيل.</p>
          </div>
        )}
        <Pagination page={page} pageSize={pageSize} total={total} onPageChange={setPage} onPageSizeChange={(size) => { setPageSize(size); setPage(1); }} />
      </div>
    </CatalogPage>
  );
}

function NotificationRow({ notification, onOpen }: { readonly notification: NotificationRecord; readonly onOpen: () => void }): ReactElement {
  const isUnread = notification.readAt === null;
  return (
    <tr>
      <td>
        <b>{notification.title}</b>
        <small>{notification.body}</small>
      </td>
      <td>{notificationKindLabel(notification.kind)}</td>
      <td>{formatDateTime(notification.createdAt)}</td>
      <td className="cell-center">
        <Badge tone={isUnread ? 'amber' : 'green'}>{isUnread ? 'غير مقروء' : 'مقروء'}</Badge>
      </td>
      <td className="cell-center">
        <button type="button" className="icon-action" aria-label="فتح الإشعار" onClick={onOpen}>
          <Icon name="arrow" />
        </button>
      </td>
    </tr>
  );
}

async function openInboxItem(notification: NotificationRecord): Promise<string | null> {
  if (notification.readAt === null) {
    await markNotificationRead(notification.id);
  }
  if (notification.resourceType === 'order') {
    return `/orders/${notification.resourceId}`;
  }
  if (notification.resourceType === 'invoice') {
    const invoice = await getInvoice(notification.resourceId);
    return `/orders/${invoice.orderId}/invoices/${invoice.id}`;
  }
  return null;
}
