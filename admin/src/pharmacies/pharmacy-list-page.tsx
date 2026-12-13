import { useDeferredValue, useState, type ReactElement } from 'react';
import { Link } from 'react-router-dom';
import { reviewPharmacy, searchPharmacies, updatePharmacyStatus } from '@/api/admin-api-client';
import { describeAdminError } from '@/api/admin-api-error';
import type { PharmacyAccountStatus, PharmacyRecord } from '@/api/api-types';
import { Pagination, ServerSearch } from '@/catalog/list-controls';
import { PageBanner, useLoad } from '@/catalog/page-state';
import { Badge } from '@/components/badge';
import { useConfirm } from '@/components/confirm-dialog';
import { Icon } from '@/components/icon';
import { CatalogPage } from '@/shell/catalog-page';

const STATUS_LABEL: Record<PharmacyAccountStatus, string> = {
  ACTIVE: 'فعّال',
  DISABLED: 'متوقف',
  PENDING: 'بانتظار الموافقة',
  REJECTED: 'مرفوض',
};

const STATUS_TONE: Record<PharmacyAccountStatus, string> = {
  ACTIVE: 'green',
  DISABLED: 'neutral',
  PENDING: 'amber',
  REJECTED: 'red',
};

/**
 * Every pharmacy account, with approval for applications that are still pending.
 */
export function PharmacyListPage(): ReactElement {
  const confirm = useConfirm();
  const [query, setQuery] = useState('');
  const [status, setStatus] = useState('ALL');
  const [page, setPage] = useState(1);
  const [pageSize, setPageSize] = useState(20);
  const [actionError, setActionError] = useState('');
  const [rejecting, setRejecting] = useState<PharmacyRecord | null>(null);
  const [reason, setReason] = useState('');
  const search = useDeferredValue(query).trim();
  const offset = (page - 1) * pageSize;
  const loaded = useLoad(
    `pharmacies-${search}-${status}-${offset}-${pageSize}`,
    () => searchPharmacies({
      search,
      status: status === 'ALL' ? undefined : status as PharmacyAccountStatus,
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
  const changeAccess = (pharmacy: PharmacyRecord): void => {
    const nextStatus = pharmacy.status === 'ACTIVE' ? 'DISABLED' : 'ACTIVE';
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
        <label className="ds-filter">
          <small>الحالة</small>
          <select
            value={status}
            onChange={(event) => {
              setStatus(event.target.value);
              setPage(1);
            }}
          >
            <option value="ALL">كل الصيدليات</option>
            <option value="PENDING">بانتظار الموافقة</option>
            <option value="ACTIVE">فعّال</option>
            <option value="REJECTED">مرفوض</option>
            <option value="DISABLED">متوقف</option>
          </select>
          <Icon name="chevron" size={14} />
        </label>
      </div>
      <div className="catalog-table-card simple-list-card">
        <table className="orders-table">
          <thead>
            <tr>
              <th>الصيدلية</th>
              <th>العنوان</th>
              <th>الموبايل</th>
              <th className="cell-center">الحالة</th>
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
                  <Badge tone={STATUS_TONE[pharmacy.status]}>{STATUS_LABEL[pharmacy.status]}</Badge>
                  {pharmacy.status === 'REJECTED' && pharmacy.rejectionReason && <small>{pharmacy.rejectionReason}</small>}
                </td>
                <td className="cell-center pharmacy-actions">
                  <Link className="status-switch enable" to={`/pharmacies/${pharmacy.id}`}>تعديل</Link>
                  {pharmacy.status === 'PENDING' && (
                    <>
                      <button type="button" className="status-switch enable" onClick={() => approve(pharmacy)}>موافقة</button>
                      <button type="button" className="status-switch" onClick={() => { setRejecting(pharmacy); setReason(''); setActionError(''); }}>رفض</button>
                    </>
                  )}
                  {(pharmacy.status === 'ACTIVE' || pharmacy.status === 'DISABLED') && (
                    <button type="button" className={`status-switch ${pharmacy.status === 'ACTIVE' ? '' : 'enable'}`} onClick={() => changeAccess(pharmacy)}>
                      {pharmacy.status === 'ACTIVE' ? 'إيقاف' : 'تفعيل'}
                    </button>
                  )}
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
