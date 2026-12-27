import { useDeferredValue, useState, type ReactElement } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { deleteManufacturer, searchManufacturers, updateManufacturerStatus } from '@/api/admin-api-client';
import { describeAdminError } from '@/api/admin-api-error';
import type { ManufacturerRecord } from '@/api/api-types';
import { DEFAULT_PAGE_SIZE, Pagination, ServerSearch } from '@/catalog/list-controls';
import { SortHeader, type ColumnSort } from '@/catalog/sort-header';
import { PageBanner, useLoad } from '@/catalog/page-state';
import { SegmentedFilter } from '@/components/segmented-filter';
import { useConfirm } from '@/components/confirm-dialog';
import { Icon } from '@/components/icon';
import { StatusMenu } from '@/components/status-menu';
import { formatGroupedDecimal } from '@/format/format-value';
import { CatalogPage } from '@/shell/catalog-page';

const MANUFACTURER_STATUS_OPTIONS = [
  { value: 'ACTIVE', label: 'فعّال', tone: 'green' },
  { value: 'DISABLED', label: 'متوقف', tone: 'neutral' },
] as const;

/**
 * Manufacturer list searched and paged by the server.
 */
export function ManufacturerListPage(): ReactElement {
  const navigate = useNavigate();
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
  const { data, errorMessage, isLoading, reload } = useLoad(
    `manufacturers-${search}-${status}-${offset}-${pageSize}-${sort?.sortBy ?? ''}-${sort?.sortDirection ?? ''}`,
    () => searchManufacturers({
      search,
      status: status === 'ALL' ? undefined : status as 'ACTIVE' | 'DISABLED',
      sortBy: sort?.sortBy,
      sortDirection: sort?.sortDirection,
      limit: pageSize,
      offset,
    }),
    describeAdminError,
  );
  const manufacturers = data?.items ?? [];
  const total = data?.total ?? 0;
  const hasFilter = search.length > 0 || status !== 'ALL';
  const changeStatus = (manufacturer: ManufacturerRecord, nextStatus: ManufacturerRecord['status']): void => {
    const isDisable = nextStatus === 'DISABLED';
    void confirm({
      title: isDisable ? 'تأكيد إيقاف الشركة؟' : 'تأكيد تفعيل الشركة؟',
      body: isDisable ? 'لن تعود متاحة عند إنشاء أو تعديل المنتجات. المنتجات الحالية لا تُحذف.' : 'ستعود الشركة متاحة للاختيار في المنتجات.',
      confirmLabel: isDisable ? 'تأكيد الإيقاف' : 'تأكيد التفعيل',
      danger: isDisable,
    }).then(async (accepted) => {
      if (!accepted) {
        return;
      }
      try {
        await updateManufacturerStatus(manufacturer.id, nextStatus);
        setActionError('');
        reload();
      } catch (error) {
        setActionError(describeAdminError(error));
      }
    });
  };
  const removeManufacturer = (manufacturer: ManufacturerRecord): void => {
    void confirm({
      title: `حذف ${manufacturer.name}؟`,
      body: 'تُحذف الشركة إذا لم يكن لها أي منتج.',
      confirmLabel: 'حذف',
      danger: true,
    }).then(async (accepted) => {
      if (!accepted) {
        return;
      }
      try {
        await deleteManufacturer(manufacturer.id);
        setActionError('');
        reload();
      } catch (error) {
        setActionError(describeAdminError(error));
      }
    });
  };
  return (
    <CatalogPage crumb="الكتالوج / الشركات المصنعة" title="الشركات المصنعة" description="الأسماء المتاحة لاختيارها في بيانات المنتجات." actionLabel="إضافة شركة" actionTo="/manufacturers/new">
      <PageBanner message={errorMessage || actionError} onRetry={reload} />
      <div className="catalog-tools manufacturer-tools">
        <ServerSearch
          label="بحث الشركات"
          placeholder="اسم الشركة المصنعة"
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
            ['ALL', 'كل الحالات'],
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
              <SortHeader label="اسم الشركة المصنعة" column="name" sort={sort} onSort={changeSort} />
              <SortHeader label="المنتجات" column="productCount" sort={sort} onSort={changeSort} align="center" firstDirection="desc" />
              <SortHeader label="الحالة" column="status" sort={sort} onSort={changeSort} align="center" />
              <th className="cell-center" />
            </tr>
          </thead>
          <tbody>
            {manufacturers.map((manufacturer) => (
              <tr key={manufacturer.id}>
                <td>
                  <b>{manufacturer.name}</b>
                </td>
                <td className="numeric-cell cell-center">
                  <b>{formatGroupedDecimal(manufacturer.productCount ?? 0)}</b>
                </td>
                <td className="cell-center">
                  <StatusMenu
                    value={manufacturer.status}
                    options={MANUFACTURER_STATUS_OPTIONS}
                    onSelect={(next) => {
                      if (next === 'ACTIVE' || next === 'DISABLED') {
                        changeStatus(manufacturer, next);
                      }
                    }}
                  />
                </td>
                <td className="cell-center">
                  <span className="row-actions">
                    <button type="button" className="icon-action" aria-label="فتح الشركة" onClick={() => navigate(`/manufacturers/${manufacturer.id}`)}>
                      <Icon name="arrow" />
                    </button>
                    <button type="button" className="icon-action danger-action" aria-label={`حذف ${manufacturer.name}`} onClick={() => removeManufacturer(manufacturer)}>
                      <Icon name="trash" />
                    </button>
                  </span>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
        {!isLoading && total === 0 && (
          <div className="ds-empty">
            <span>
              <Icon name="search" />
            </span>
            <b>{hasFilter ? 'لا توجد شركات مطابقة' : 'لا توجد شركات مصنعة'}</b>
            <p>{hasFilter ? 'لا توجد نتائج لهذا البحث.' : 'أضف أول شركة ليصبح بالإمكان اختيارها في المنتج.'}</p>
            {!hasFilter && (
              <Link className="ds-btn ds-secondary" to="/manufacturers/new">
                إضافة شركة
              </Link>
            )}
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
