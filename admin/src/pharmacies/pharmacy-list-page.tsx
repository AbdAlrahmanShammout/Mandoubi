import { useDeferredValue, useState, type ReactElement } from 'react';
import { Link } from 'react-router-dom';
import { reviewPharmacy, searchPharmacies, updatePharmacyStatus } from '@/api/admin-api-client';
import { describeAdminError } from '@/api/admin-api-error';
import type { PharmacyAccountStatus, PharmacyRecord } from '@/api/api-types';
import { DEFAULT_PAGE_SIZE, Pagination, ServerSearch } from '@/catalog/list-controls';
import { SortHeader, type ColumnSort } from '@/catalog/sort-header';
import { PageBanner, useLoad } from '@/catalog/page-state';
import { useConfirm } from '@/components/confirm-dialog';
import { Icon } from '@/components/icon';
import { SegmentedFilter } from '@/components/segmented-filter';
import { StatusMenu } from '@/components/status-menu';
import { CatalogPage } from '@/shell/catalog-page';

const ACCESS_OPTIONS = [
  { value: 'ACTIVE', label: 'فعّال', tone: 'green' },
  { value: 'DISABLED', label: 'متوقف', tone: 'neutral' },
] as const;

const PENDING_OPTIONS = [
  { value: 'PENDING', label: 'بانتظار الموافقة', tone: 'amber' },
  { value: 'ACTIVE', label: 'فعّال', tone: 'green' },
  { value: 'REJECTED', label: 'مرفوض', tone: 'red' },
] as const;

function pharmacyStatusOptions(status: PharmacyAccountStatus): readonly { readonly value: string; readonly label: string; readonly tone: string }[] {
  if (status === 'PENDING') {
    return PENDING_OPTIONS;
  }
  if (status === 'ACTIVE' || status === 'DISABLED') {
    return ACCESS_OPTIONS;
  }
  return [{ value: 'REJECTED', label: 'مرفوض', tone: 'red' }];
}

/**
 * Every pharmacy account, with approval for applications that are still pending.
 */
export function PharmacyListPage(): ReactElement {
  const confirm = useConfirm();
  const [query, setQuery] = useState('');
  const [status, setStatus] = useState('ALL');
  const [page, setPage] = useState(1);
  const [pageSize, setPageSize] = useState(DEFAULT_PAGE_SIZE);
  const [sort, setSort] = useState<ColumnSort | null>(null);
  const [actionError, setActionError] = useState('');
  const [rejecting, setRejecting] = useState<PharmacyRecord | null>(null);
  const [reason, setReason] = useState('');
  const search = useDeferredValue(query).trim();
  const offset = (page - 1) * pageSize;
  const changeSort = (next: ColumnSort): void => {
    setSort(next);
    setPage(1);
  };
  const loaded = useLoad(
    `pharmacies-${search}-${status}-${offset}-${pageSize}-${sort?.sortBy ?? ''}-${sort?.sortDirection ?? ''}`,
    () => searchPharmacies({
      search,
      status: status === 'ALL' ? undefined : status as PharmacyAccountStatus,
      sortBy: sort?.sortBy,
      sortDirection: sort?.sortDirection,
      limit: pageSize,
      offset,
    }),
    describeAdminError,
  );
  const pharmacies = loaded.data?.items ?? [];
  const total = loaded.data?.total ?? 0;
  const hasFilter = search.length > 0 || status !== 'ALL';
  const approve = (pharmacy: PharmacyRecord): void => {
    void confirm({
      title: 'الموافقة على الصيدلية؟',
      body: `سيصبح حساب ${pharmacy.name} فعّالاً ويمكنه تسجيل الدخول.`,
      confirmLabel: 'موافقة',
    }).then(async (accepted) => {
      if (!accepted) {
        return;
      }
      try {
        await reviewPharmacy(pharmacy.id, { decision: 'APPROVE' });
        setActionError('');
        loaded.reload();
      } catch (error) {
        setActionError(describeAdminError(error));
      }
    });
  };
  const reject = async (): Promise<void> => {
    if (!rejecting) {
      return;
    }
    const trimmed = reason.trim();
    if (trimmed.length < 2) {
      setActionError('اكتب سبب الرفض.');
      return;
    }
    try {
      await reviewPharmacy(rejecting.id, { decision: 'REJECT', reason: trimmed });
      setRejecting(null);
      setReason('');
      setActionError('');
      loaded.reload();
    } catch (error) {
      setActionError(describeAdminError(error));
    }
  };
  const changeAccess = (pharmacy: PharmacyRecord, nextStatus: 'ACTIVE' | 'DISABLED'): void => {
    const isDisable = nextStatus === 'DISABLED';
    void confirm({
      title: isDisable ? 'إيقاف الصيدلية؟' : 'تفعيل الصيدلية؟',
      body: isDisable ? 'لن يتمكن الحساب من تسجيل الدخول.' : 'سيعود الحساب قادراً على تسجيل الدخول.',
      confirmLabel: isDisable ? 'إيقاف' : 'تفعيل',
      danger: isDisable,
    }).then(async (accepted) => {
      if (!accepted) {
        return;
      }
      try {
        await updatePharmacyStatus(pharmacy.id, nextStatus);
        setActionError('');
        loaded.reload();
      } catch (error) {
        setActionError(describeAdminError(error));
      }
    });
  };
  const chooseStatus = (pharmacy: PharmacyRecord, next: string): void => {
    if (next === pharmacy.status) {
      return;
    }
    if (pharmacy.status === 'PENDING' && next === 'ACTIVE') {
      approve(pharmacy);
      return;
    }
    if (pharmacy.status === 'PENDING' && next === 'REJECTED') {
      setRejecting(pharmacy);
      setReason('');
      setActionError('');
      return;
    }
    if (next === 'ACTIVE' || next === 'DISABLED') {
      changeAccess(pharmacy, next);
    }
  };
  return (
    <CatalogPage crumb="الصيدليات" title="الصيدليات" description="الحسابات التي أنشأتها الإدارة فعّالة مباشرة. طلبات التطبيق تبقى بانتظار الموافقة. يمكن تعديل بيانات أي حساب." actionLabel="صيدلية جديدة" actionTo="/pharmacies/new">
      <PageBanner message={loaded.errorMessage || actionError} onRetry={loaded.reload} />
      <div className="catalog-tools">
        <ServerSearch
          label="بحث الصيدليات"
          placeholder="الاسم، صاحب الترخيص، الموبايل، أو العنوان"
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
            ['ALL', 'كل الصيدليات'],
            ['PENDING', 'بانتظار الموافقة'],
            ['ACTIVE', 'فعّال'],
            ['REJECTED', 'مرفوض'],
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
              <SortHeader label="الصيدلية" column="name" sort={sort} onSort={changeSort} />
              <SortHeader label="العنوان" column="address" sort={sort} onSort={changeSort} />
              <SortHeader label="الموبايل" column="mobileNumber" sort={sort} onSort={changeSort} />
              <SortHeader label="الحالة" column="status" sort={sort} onSort={changeSort} align="center" />
              <th className="cell-center">إجراء</th>
            </tr>
          </thead>
          <tbody>
            {pharmacies.map((pharmacy) => (
              <tr key={pharmacy.id}>
                <td>
                  <b>{pharmacy.name}</b>
                  <small>{pharmacy.licenseHolderName}</small>
                </td>
                <td>{pharmacy.address}</td>
                <td dir="ltr">{pharmacy.mobileNumber}</td>
                <td className="cell-center">
                  <StatusMenu value={pharmacy.status} options={pharmacyStatusOptions(pharmacy.status)} onSelect={(next) => chooseStatus(pharmacy, next)} />
                  {pharmacy.status === 'REJECTED' && pharmacy.rejectionReason && <small>{pharmacy.rejectionReason}</small>}
                </td>
                <td className="cell-center pharmacy-actions">
                  <Link className="status-switch enable" to={`/pharmacies/${pharmacy.id}`}>تعديل</Link>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
        {!loaded.isLoading && total === 0 && (
          <div className="ds-empty">
            <span><Icon name="search" /></span>
            <b>{hasFilter ? 'لا توجد صيدليات مطابقة' : 'لا توجد صيدليات'}</b>
            <p>{status === 'PENDING' ? 'لا توجد طلبات بانتظار الموافقة.' : 'أضف صيدلية أو انتظر طلب تسجيل من التطبيق.'}</p>
            {!hasFilter && <Link className="ds-btn ds-secondary" to="/pharmacies/new">صيدلية جديدة</Link>}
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
      {rejecting && (
        <div className="prototype-modal-backdrop">
          <section className="ds-dialog prototype-modal" role="dialog" aria-modal="true">
            <h3>رفض {rejecting.name}</h3>
            <p>يظهر السبب للصيدلية عند محاولة تسجيل الدخول.</p>
            <label className="field">
              <span>سبب الرفض</span>
              <textarea value={reason} onChange={(event) => setReason(event.target.value)} rows={3} />
            </label>
            <div>
              <button type="button" className="ds-btn ds-secondary" onClick={() => setRejecting(null)}>تراجع</button>
              <button type="button" className="ds-btn ds-danger" onClick={() => void reject()}>رفض الطلب</button>
            </div>
          </section>
        </div>
      )}
    </CatalogPage>
  );
}
