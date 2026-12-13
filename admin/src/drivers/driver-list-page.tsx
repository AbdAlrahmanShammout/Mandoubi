import { useDeferredValue, useState, type ReactElement } from 'react';
import { Link } from 'react-router-dom';
import { searchDrivers, updateDriverStatus } from '@/api/admin-api-client';
import { describeAdminError } from '@/api/admin-api-error';
import type { DriverRecord } from '@/api/api-types';
import { Pagination, ServerSearch } from '@/catalog/list-controls';
import { PageBanner, useLoad } from '@/catalog/page-state';
import { Badge } from '@/components/badge';
import { useConfirm } from '@/components/confirm-dialog';
import { Icon } from '@/components/icon';
import { CatalogPage } from '@/shell/catalog-page';

/**
 * Every driver account, with a switch between active and disabled sign-in.
 */
export function DriverListPage(): ReactElement {
  const confirm = useConfirm();
  const [query, setQuery] = useState('');
  const [status, setStatus] = useState('ALL');
  const [page, setPage] = useState(1);
  const [pageSize, setPageSize] = useState(20);
  const [actionError, setActionError] = useState('');
  const search = useDeferredValue(query).trim();
  const offset = (page - 1) * pageSize;
  const loaded = useLoad(
    `drivers-${search}-${status}-${offset}-${pageSize}`,
    () => searchDrivers({
      search,
      status: status === 'ALL' ? undefined : status as DriverRecord['status'],
      limit: pageSize,
      offset,
    }),
    describeAdminError,
  );
  const drivers = loaded.data?.items ?? [];
  const total = loaded.data?.total ?? 0;
  const hasFilter = search.length > 0 || status !== 'ALL';
  const changeAccess = (driver: DriverRecord): void => {
    const nextStatus = driver.status === 'ACTIVE' ? 'DISABLED' : 'ACTIVE';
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
        <label className="ds-filter">
          <small>الحالة</small>
          <select
            value={status}
            onChange={(event) => {
              setStatus(event.target.value);
              setPage(1);
            }}
          >
            <option value="ALL">كل السائقين</option>
            <option value="ACTIVE">فعّال</option>
            <option value="DISABLED">متوقف</option>
          </select>
          <Icon name="chevron" size={14} />
        </label>
      </div>
      <div className="catalog-table-card simple-list-card">
        <table className="orders-table">
          <thead>
            <tr>
              <th>السائق</th>
              <th>الموبايل</th>
              <th className="cell-center">الحالة</th>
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
                  <Badge tone={driver.status === 'ACTIVE' ? 'green' : 'neutral'}>{driver.status === 'ACTIVE' ? 'فعّال' : 'متوقف'}</Badge>
                </td>
                <td className="cell-center pharmacy-actions">
                  <Link className="status-switch enable" to={`/drivers/${driver.id}`}>تعديل</Link>
                  <button type="button" className={`status-switch ${driver.status === 'ACTIVE' ? '' : 'enable'}`} onClick={() => changeAccess(driver)}>
                    {driver.status === 'ACTIVE' ? 'إيقاف' : 'تفعيل'}
                  </button>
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
