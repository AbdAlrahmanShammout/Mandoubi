import { useDeferredValue, useState, type ReactElement } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { searchProducts, updateProduct } from '@/api/admin-api-client';
import { describeAdminError } from '@/api/admin-api-error';
import type { ProductAvailability, ProductCategory, ProductRecord, ProductStatus } from '@/api/api-types';
import { Pagination, ServerSearch } from '@/catalog/list-controls';
import { ProductImage } from '@/catalog/product-image';
import { PageBanner, useLoad } from '@/catalog/page-state';
import { categoryLabel } from '@/catalog/catalog-labels';
import { Badge } from '@/components/badge';
import { useConfirm } from '@/components/confirm-dialog';
import { Icon } from '@/components/icon';
import { SegmentedFilter } from '@/components/segmented-filter';
import { StatusMenu } from '@/components/status-menu';
import { formatGroupedDecimal } from '@/format/format-value';
import { CatalogPage } from '@/shell/catalog-page';

const PRODUCT_STATUS_OPTIONS = [
  { value: 'ACTIVE', label: 'فعّال', tone: 'green' },
  { value: 'DISABLED', label: 'متوقف', tone: 'neutral' },
] as const;

const PRODUCT_AVAILABILITY_OPTIONS = [
  { value: 'AVAILABLE', label: 'متوفر', tone: 'green' },
  { value: 'UNAVAILABLE', label: 'غير متوفر', tone: 'red' },
] as const;

const PRODUCT_CATEGORY_OPTIONS = [
  { value: 'NATIONAL_MEDICINE', label: 'أدوية وطنية', tone: 'green' },
  { value: 'FOREIGN_MEDICINE', label: 'أدوية أجنبية', tone: 'blue' },
  { value: 'ACCESSORY', label: 'إكسسوارات', tone: 'amber' },
] as const;

/**
 * Product list searched and paged by the server.
 */
export function ProductListPage(): ReactElement {
  const navigate = useNavigate();
  const confirm = useConfirm();
  const [query, setQuery] = useState('');
  const [category, setCategory] = useState('ALL');
  const [availability, setAvailability] = useState('ALL');
  const [status, setStatus] = useState('ALL');
  const [page, setPage] = useState(1);
  const [pageSize, setPageSize] = useState(20);
  const [actionError, setActionError] = useState('');
  const search = useDeferredValue(query).trim();
  const offset = (page - 1) * pageSize;
  const { data, errorMessage, isLoading, reload } = useLoad(
    `products-${search}-${category}-${availability}-${status}-${offset}-${pageSize}`,
    () => searchProducts({
      search,
      category: category === 'ALL' ? undefined : category as ProductCategory,
      availability: availability === 'ALL' ? undefined : availability as ProductAvailability,
      status: status === 'ALL' ? undefined : status as ProductStatus,
      limit: pageSize,
      offset,
    }),
    describeAdminError,
  );
  const products = data?.items ?? [];
  const total = data?.total ?? 0;
  const hasFilter = search.length > 0 || category !== 'ALL' || availability !== 'ALL' || status !== 'ALL';
  const changeStatus = (product: ProductRecord, nextStatus: ProductStatus): void => {
    const isDisable = nextStatus === 'DISABLED';
    void confirm({
      title: isDisable ? 'إيقاف المنتج؟' : 'تفعيل المنتج؟',
      body: isDisable ? 'لن يعود متاحاً للطلب.' : 'سيعود قابلاً للطلب إذا كان متوفراً.',
      confirmLabel: isDisable ? 'إيقاف' : 'تفعيل',
      danger: isDisable,
    }).then(async (accepted) => {
      if (!accepted) {
        return;
      }
      try {
        await updateProduct(product.id, { status: nextStatus });
        setActionError('');
        reload();
      } catch (error) {
        setActionError(describeAdminError(error));
      }
    });
  };
  const changeCategory = (product: ProductRecord, nextCategory: ProductCategory): void => {
    void confirm({
      title: 'تغيير فئة المنتج؟',
      body: `سيُصنَّف ضمن ${categoryLabel(nextCategory)}، وتُجمع طلباته الجديدة في فاتورة هذه الفئة.`,
      confirmLabel: 'تغيير الفئة',
    }).then(async (accepted) => {
      if (!accepted) {
        return;
      }
      try {
        await updateProduct(product.id, { category: nextCategory });
        setActionError('');
        reload();
      } catch (error) {
        setActionError(describeAdminError(error));
      }
    });
  };
  const changeAvailability = (product: ProductRecord, nextAvailability: ProductAvailability): void => {
    const isUnavailable = nextAvailability === 'UNAVAILABLE';
    void confirm({
      title: isUnavailable ? 'تعليم المنتج غير متوفر؟' : 'تعليم المنتج متوفراً؟',
      body: isUnavailable ? 'لن تستطيع الصيدليات طلبه حالياً.' : 'سيعود قابلاً للطلب إذا كان فعّالاً.',
      confirmLabel: isUnavailable ? 'غير متوفر' : 'متوفر',
      danger: isUnavailable,
    }).then(async (accepted) => {
      if (!accepted) {
        return;
      }
      try {
        await updateProduct(product.id, { availability: nextAvailability });
        setActionError('');
        reload();
      } catch (error) {
        setActionError(describeAdminError(error));
      }
    });
  };
  return (
    <CatalogPage crumb="الكتالوج / المنتجات" title="المنتجات" description="إدارة المنتجات والأسعار والمخزون في المستودعات." actionLabel="إضافة منتج" actionTo="/products/new">
      <PageBanner message={errorMessage || actionError} onRetry={reload} />
      <div className="catalog-tools">
        <ServerSearch
          label="بحث المنتجات"
          placeholder="الاسم أو الباركود أو المادة الفعالة"
          value={query}
          onChange={(value) => {
            setQuery(value);
            setPage(1);
          }}
        />
        <SegmentedFilter label="الفئة" value={category} onChange={(value) => { setCategory(value); setPage(1); }} options={[['ALL', 'كل الفئات'], ['NATIONAL_MEDICINE', 'أدوية وطنية'], ['FOREIGN_MEDICINE', 'أدوية أجنبية'], ['ACCESSORY', 'إكسسوارات']]} />
        <SegmentedFilter label="التوفر" value={availability} onChange={(value) => { setAvailability(value); setPage(1); }} options={[['ALL', 'الكل'], ['AVAILABLE', 'متوفر'], ['UNAVAILABLE', 'غير متوفر']]} />
        <SegmentedFilter label="الحالة" value={status} onChange={(value) => { setStatus(value); setPage(1); }} options={[['ALL', 'الكل'], ['ACTIVE', 'فعّال'], ['DISABLED', 'متوقف']]} />
      </div>
      <div className="catalog-table-card">
        <div className="catalog-table-meta">
          <span>{total} منتجاً</span>
          <small>النتائج مرتبة بحسب آخر تعديل</small>
        </div>
        <table className="orders-table product-list-table">
          <thead>
            <tr>
              <th className="cell-center">الصورة</th>
              <th>المنتج</th>
              <th>الباركود</th>
              <th>الشركة المصنعة</th>
              <th className="cell-center">الفئة</th>
              <th className="cell-center">التوفر</th>
              <th className="cell-center">الحالة</th>
              <th className="cell-center">عملة الفاتورة</th>
              <th>المستودع الأساسي</th>
              <th className="cell-center">المتاح</th>
              <th className="cell-center">العرض</th>
              <th className="cell-center" />
            </tr>
          </thead>
          <tbody>
            {products.map((product) => (
              <ProductRow
                key={product.id}
                product={product}
                onOpen={() => navigate(`/products/${product.id}`)}
                onCategory={(next) => changeCategory(product, next)}
                onStatus={(next) => changeStatus(product, next)}
                onAvailability={(next) => changeAvailability(product, next)}
              />
            ))}
          </tbody>
        </table>
        {!isLoading && total === 0 && (
          <div className="ds-empty">
            <span>
              <Icon name={hasFilter ? 'search' : 'products'} />
            </span>
            <b>{hasFilter ? 'لا توجد منتجات مطابقة' : 'لا توجد منتجات'}</b>
            <p>{hasFilter ? 'لا توجد نتائج لهذا البحث.' : 'أضف أول منتج بعد إنشاء شركة مصنّعة ومستودع.'}</p>
            {!hasFilter && (
              <Link className="ds-btn ds-secondary" to="/products/new">
                إضافة منتج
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

function ProductRow({ product, onOpen, onCategory, onStatus, onAvailability }: {
  readonly product: ProductRecord;
  readonly onOpen: () => void;
  readonly onCategory: (category: ProductCategory) => void;
  readonly onStatus: (status: ProductStatus) => void;
  readonly onAvailability: (availability: ProductAvailability) => void;
}): ReactElement {
  const primary = product.stocks.find((stock) => stock.isPrimary);
  return (
    <tr>
      <td className="cell-center">
        <div className="table-thumbnail"><ProductImage src={product.imageUrl} /></div>
      </td>
      <td>
        <b>{product.name}</b>
        <small>{product.activeIngredient}</small>
      </td>
      <td>
        <span className="barcode">{product.barcode}</span>
      </td>
      <td>{product.manufacturerName}</td>
      <td className="cell-center">
        <StatusMenu
          value={product.category}
          options={PRODUCT_CATEGORY_OPTIONS}
          onSelect={(next) => {
            if (next === 'NATIONAL_MEDICINE' || next === 'FOREIGN_MEDICINE' || next === 'ACCESSORY') {
              onCategory(next);
            }
          }}
        />
      </td>
      <td className="cell-center">
        <StatusMenu
          value={product.availability}
          options={PRODUCT_AVAILABILITY_OPTIONS}
          onSelect={(next) => {
            if (next === 'AVAILABLE' || next === 'UNAVAILABLE') {
              onAvailability(next);
            }
          }}
        />
      </td>
      <td className="cell-center">
        <StatusMenu
          value={product.status}
          options={PRODUCT_STATUS_OPTIONS}
          onSelect={(next) => {
            if (next === 'ACTIVE' || next === 'DISABLED') {
              onStatus(next);
            }
          }}
        />
      </td>
      <td className="cell-center">
        <b>{product.invoiceCurrency === 'SYP' ? 'ل.س' : 'USD'}</b>
      </td>
      <td>{primary?.warehouseName ?? '—'}</td>
      <td className="numeric-cell cell-center">
        <b>{formatGroupedDecimal(primary?.availableQuantity ?? 0)}</b>
      </td>
      <td className="cell-center">{product.offerActive ? <Badge tone="amber">عرض فعّال</Badge> : <span className="muted-dash">—</span>}</td>
      <td className="cell-center">
        <button type="button" className="icon-action" aria-label="فتح المنتج" onClick={onOpen}>
          <Icon name="arrow" />
        </button>
      </td>
    </tr>
  );
}
