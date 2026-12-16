import { useDeferredValue, useState, type ReactElement } from 'react';
import { Link } from 'react-router-dom';
import { searchDrivers, updateDriverStatus } from '@/api/admin-api-client';
import { describeAdminError } from '@/api/admin-api-error';
import type { DriverRecord } from '@/api/api-types';
import { DEFAULT_PAGE_SIZE, Pagination, ServerSearch } from '@/catalog/list-controls';
import { SortHeader, type ColumnSort } from '@/catalog/sort-header';
import { PageBanner, useLoad } from '@/catalog/page-state';
import { useConfirm } from '@/components/confirm-dialog';
import { Icon } from '@/components/icon';
import { SegmentedFilter } from '@/components/segmented-filter';
import { StatusMenu } from '@/components/status-menu';
import { CatalogPage } from '@/shell/catalog-page';

const DRIVER_STATUS_OPTIONS = [
  { value: 'ACTIVE', label: 'فعّال', tone: 'green' },
  { value: 'DISABLED', label: 'متوقف', tone: 'neutral' },
] as const;

/**
 * Every driver account, with a switch between active and disabled sign-in.
 */
export function DriverListPage(): ReactElement {
  const confirm = useConfirm();
  const [query, setQuery] = useState('');
  const [status, setStatus] = useState('ALL');
  const [page, setPage] = useState(1);
  const [pageSize, setPageSize] = useState(DEFAULT_PAGE_SIZE);
  const [sort, setSort] = useState<ColumnSort | null>(null);
  const [actionError, setActionError] = useState('');
  const search = useDeferredValue(query).trim();
  const offset = (page - 1) * pageSize;
  const changeSort = (next: ColumnSort): void => {
    setSort(next);
    setPage(1);
  };
  const loaded = useLoad(
    `drivers-${search}-${status}-${offset}-${pageSize}-${sort?.sortBy ?? ''}-${sort?.sortDirection ?? ''}`,
    () => searchDrivers({
      search,
      status: status === 'ALL' ? undefined : status as DriverRecord['status'],
      sortBy: sort?.sortBy,
      sortDirection: sort?.sortDirection,
      limit: pageSize,
      offset,
    }),
    describeAdminError,
  );
  const drivers = loaded.data?.items ?? [];
  const total = loaded.data?.total ?? 0;
  const hasFilter = search.length > 0 || status !== 'ALL';
  const changeAccess = (driver: DriverRecord, nextStatus: DriverRecord['status']): void => {
    const isDisable = nextStatus === 'DISABLED';
    void confirm({
      title: isDisable ? 'إيقاف السائق؟' : 'تفعيل السائق؟',
      body: isDisable ? `لن يتمكن ${driver.name} من تسجيل الدخول أو استلام طلبات جديدة.` : `سيعود ${driver.name} قادراً على تسجيل الدخول واستلام الطلبات.`,
      confirmLabel: isDisable ? 'إيقاف' : 'تفعيل',
      danger: isDisable,
    }).then(async (accepted) => {
      if (!accepted) {
        return;
      }
      try {
        await updateDriverStatus(driver.id, nextStatus);
        setActionError('');
        loaded.reload();
      } catch (error) {
        setActionError(describeAdminError(error));
      }
    });
  };
  return (
    <CatalogPage crumb="السائقون" title="السائقون" description="حسابات الموزعين. المسؤول ينشئ الحساب، ويعدّل بياناته، ثم يوقف الدخول أو يعيده." actionLabel="سائق جديد" actionTo="/drivers/new">
      <PageBanner message={loaded.errorMessage || actionError} onRetry={loaded.reload} />
      <div className="catalog-tools">
        <ServerSearch
          label="بحث السائقين"
          placeholder="الاسم، رقم الموبايل، أو الرقم"
          value={query}
          onChange={(value) => {
            setQuery(value);
            setPage(1);
          }}
        />
        <SegmentedFilter
          label="الحالة"
          value={status}
          options={[
            ['ALL', 'كل السائقين'],
            ['ACTIVE', 'فعّال'],
            ['DISABLED', 'متوقف'],
          ]}
          onChange={(value) => {
            setStatus(value);
            setPage(1);
          }}
        />
      </div>
      <div className="catalog-table-card simple-list-card">
        <table className="orders-table">
          <thead>
            <tr>
              <SortHeader label="السائق" column="name" sort={sort} onSort={changeSort} />
              <SortHeader label="الموبايل" column="mobileNumber" sort={sort} onSort={changeSort} />
              <SortHeader label="الحالة" column="status" sort={sort} onSort={changeSort} align="center" />
              <th className="cell-center">إجراء</th>
            </tr>
          </thead>
          <tbody>
            {drivers.map((driver) => (
              <tr key={driver.id}>
                <td>
                  <b>{driver.name}</b>
                  <small>#{driver.id}</small>
                </td>
                <td dir="ltr">{driver.mobileNumber}</td>
                <td className="cell-center">
                  <StatusMenu
                    value={driver.status}
                    options={DRIVER_STATUS_OPTIONS}
                    onSelect={(next) => {
                      if (next === 'ACTIVE' || next === 'DISABLED') {
                        changeAccess(driver, next);
                      }
                    }}
                  />
                </td>
                <td className="cell-center pharmacy-actions">
                  <Link className="status-switch enable" to={`/drivers/${driver.id}`}>تعديل</Link>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
        {!loaded.isLoading && total === 0 && (
          <div className="ds-empty">
            <span><Icon name="search" /></span>
            <b>{hasFilter ? 'لا يوجد سائقون مطابقون' : 'لا يوجد سائقون'}</b>
            <p>أضف حساب موزع ليتمكن من تسجيل الدخول في تطبيق السائق.</p>
            {!hasFilter && <Link className="ds-btn ds-secondary" to="/drivers/new">سائق جديد</Link>}
          </div>
        )}
        <Pagination
          page={page}
          pageSize={pageSize}
          total={total}
          onPageChange={setPage}
          onPageSizeChange={(next) => {
            setPageSize(next);
            setPage(1);
          }}
        />
      </div>
    </CatalogPage>
  );
}
