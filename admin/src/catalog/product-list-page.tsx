import { useDeferredValue, useEffect, useState, type ReactElement } from 'react';
import { createPortal } from 'react-dom';
import { Link, useNavigate } from 'react-router-dom';
import { deleteProduct, listManufacturers, listWarehouses, searchProducts, updateProduct } from '@/api/admin-api-client';
import { describeAdminError } from '@/api/admin-api-error';
import type { ProductAvailability, ProductCategory, ProductRecord, ProductStatus } from '@/api/api-types';
import { DEFAULT_PAGE_SIZE, Pagination, ServerSearch } from '@/catalog/list-controls';
import { SortHeader, type ColumnSort } from '@/catalog/sort-header';
import { ProductImage } from '@/catalog/product-image';
import { PageBanner, useLoad } from '@/catalog/page-state';
import { categoryLabel } from '@/catalog/catalog-labels';
import { Badge } from '@/components/badge';
import { useConfirm } from '@/components/confirm-dialog';
import { Icon } from '@/components/icon';
import { SegmentedFilter } from '@/components/segmented-filter';
import { StatusMenu } from '@/components/status-menu';
import { formatGroupedDecimal, formatOldSypAmount, formatSypAmount } from '@/format/format-value';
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
  const [manufacturerId, setManufacturerId] = useState('');
  const [warehouseId, setWarehouseId] = useState('');
  const [availableAbove, setAvailableAbove] = useState('');
  const [offer, setOffer] = useState('ALL');
  const [page, setPage] = useState(1);
  const [pageSize, setPageSize] = useState(DEFAULT_PAGE_SIZE);
  const [sort, setSort] = useState<ColumnSort | null>(null);
  const [actionError, setActionError] = useState('');
  const search = useDeferredValue(query).trim();
  const availableText = useDeferredValue(availableAbove).trim();
  const availableMinimum = readAvailableAbove(availableText);
  const offset = (page - 1) * pageSize;
  const manufacturers = useLoad('product-filter-manufacturers', listManufacturers, describeAdminError);
  const warehouses = useLoad('product-filter-warehouses', listWarehouses, describeAdminError);
  const changeSort = (next: ColumnSort): void => {
    setSort(next);
    setPage(1);
  };
  const { data, errorMessage, isLoading, reload } = useLoad(
    `products-${search}-${category}-${availability}-${status}-${manufacturerId}-${warehouseId}-${availableMinimum ?? ''}-${offer}-${offset}-${pageSize}-${sort?.sortBy ?? ''}-${sort?.sortDirection ?? ''}`,
    () => searchProducts({
      search,
      category: category === 'ALL' ? undefined : category as ProductCategory,
      availability: availability === 'ALL' ? undefined : availability as ProductAvailability,
      status: status === 'ALL' ? undefined : status as ProductStatus,
      manufacturerId: manufacturerId === '' ? undefined : Number(manufacturerId),
      primaryWarehouseId: warehouseId === '' ? undefined : Number(warehouseId),
      availableAbove: availableMinimum,
      offer: offer === 'ALL' ? undefined : offer as 'ACTIVE' | 'NONE',
      sortBy: sort?.sortBy,
      sortDirection: sort?.sortDirection,
      limit: pageSize,
      offset,
    }),
    describeAdminError,
  );
  const products = data?.items ?? [];
  const total = data?.total ?? 0;
  const hasFilter = search.length > 0 || category !== 'ALL' || availability !== 'ALL' || status !== 'ALL' || manufacturerId !== '' || warehouseId !== '' || availableText.length > 0 || offer !== 'ALL';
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
  const removeProduct = (product: ProductRecord): void => {
    void confirm({
      title: `حذف ${product.name}؟`,
      body: 'يُحذف المنتج إذا لم تكن له أي فاتورة.',
      confirmLabel: 'حذف',
      danger: true,
    }).then(async (accepted) => {
      if (!accepted) {
        return;
      }
      try {
        await deleteProduct(product.id);
        setActionError('');
        reload();
      } catch (error) {
        setActionError(describeAdminError(error));
      }
    });
  };
  return (
    <CatalogPage crumb="الكتالوج / المنتجات" title="المنتجات" description="إدارة المنتجات والأسعار والمخزون في المستودعات." actionLabel="إضافة منتج" actionTo="/products/new">
      <PageBanner message={errorMessage || manufacturers.errorMessage || warehouses.errorMessage || actionError} onRetry={() => { reload(); manufacturers.reload(); warehouses.reload(); }} />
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
        <label className="ds-filter filter-select">
          <small>الشركة المصنعة</small>
          <select aria-label="الشركة المصنعة" value={manufacturerId} onChange={(event) => { setManufacturerId(event.target.value); setPage(1); }}>
            <option value="">كل الشركات</option>
            {(manufacturers.data ?? []).map((manufacturer) => (
              <option key={manufacturer.id} value={manufacturer.id}>{manufacturer.name}</option>
            ))}
          </select>
          <Icon name="chevron" size={14} />
        </label>
        <label className="ds-filter filter-select">
          <small>المستودع الأساسي</small>
          <select aria-label="المستودع الأساسي" value={warehouseId} onChange={(event) => { setWarehouseId(event.target.value); setPage(1); }}>
            <option value="">كل المستودعات</option>
            {(warehouses.data ?? []).map((warehouse) => (
              <option key={warehouse.id} value={warehouse.id}>{warehouse.name}</option>
            ))}
          </select>
          <Icon name="chevron" size={14} />
        </label>
        <label className="ds-filter filter-number">
          <small>المتاح أكثر من</small>
          <input
            type="number"
            min={0}
            inputMode="numeric"
            dir="ltr"
            placeholder="مثال: 10"
            aria-label="الكمية المتاحة أكثر من"
            title="يُظهر المنتجات التي تزيد كميتها المتاحة في المستودع الأساسي عن هذا الرقم"
            value={availableAbove}
            onChange={(event) => {
              setAvailableAbove(event.target.value);
              setPage(1);
            }}
          />
        </label>
        <div className="choice-filters">
          <SegmentedFilter label="الفئة" value={category} onChange={(value) => { setCategory(value); setPage(1); }} options={[['ALL', 'كل الفئات'], ['NATIONAL_MEDICINE', 'أدوية وطنية'], ['FOREIGN_MEDICINE', 'أدوية أجنبية'], ['ACCESSORY', 'إكسسوارات']]} />
          <SegmentedFilter label="التوفر" value={availability} onChange={(value) => { setAvailability(value); setPage(1); }} options={[['ALL', 'الكل'], ['AVAILABLE', 'متوفر'], ['UNAVAILABLE', 'غير متوفر']]} />
          <SegmentedFilter label="الحالة" value={status} onChange={(value) => { setStatus(value); setPage(1); }} options={[['ALL', 'الكل'], ['ACTIVE', 'فعّال'], ['DISABLED', 'متوقف']]} />
          <SegmentedFilter label="العرض" value={offer} onChange={(value) => { setOffer(value); setPage(1); }} options={[['ALL', 'الكل'], ['ACTIVE', 'عليها عرض'], ['NONE', 'بدون عرض']]} />
        </div>
      </div>
      <div className="catalog-table-card">
        <div className="catalog-table-meta">
          <span>{total} منتجاً</span>
          <small>{sort ? 'النتائج مرتبة حسب العمود المختار' : 'النتائج مرتبة بحسب آخر تعديل'}</small>
        </div>
        <table className="orders-table product-list-table">
          <thead>
            <tr>
              <th className="cell-center">الصورة</th>
              <SortHeader label="المنتج" column="name" sort={sort} onSort={changeSort} />
              <SortHeader label="الباركود" column="barcode" sort={sort} onSort={changeSort} />
              <SortHeader label="الشركة المصنعة" column="manufacturer" sort={sort} onSort={changeSort} />
              <SortHeader label="الفئة" column="category" sort={sort} onSort={changeSort} align="center" />
              <SortHeader label="التوفر" column="availability" sort={sort} onSort={changeSort} align="center" />
              <SortHeader label="الحالة" column="status" sort={sort} onSort={changeSort} align="center" />
              <SortHeader label="السعر" column="pharmacyPrice" sort={sort} onSort={changeSort} firstDirection="desc" />
              <SortHeader label="المستودع الأساسي" column="warehouse" sort={sort} onSort={changeSort} />
              <SortHeader label="المتاح" column="availableQuantity" sort={sort} onSort={changeSort} align="center" firstDirection="desc" />
              <SortHeader label="العرض" column="offer" sort={sort} onSort={changeSort} align="center" />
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
                onDelete={() => removeProduct(product)}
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

function readAvailableAbove(value: string): number | undefined {
  if (!/^\d+$/.test(value)) {
    return undefined;
  }
  const parsed = Number(value);
  return Number.isSafeInteger(parsed) ? parsed : undefined;
}

function ProductPrices({ product }: { readonly product: ProductRecord }): ReactElement {
  const usesSyp = product.invoiceCurrency === 'SYP';
  const unit = usesSyp ? 'ل.س' : '$';
  const pharmacyAmount = usesSyp ? product.pharmacyPriceSyp : product.pharmacyPriceUsd;
  const consumerAmount = usesSyp ? product.consumerPriceSyp : product.consumerPriceUsd;
  return (
    <div className="price-pair">
      <PriceLine kind="pharmacy" amount={pharmacyAmount} unit={unit} label="سعر الصيدلية" />
      <PriceLine kind="consumer" amount={consumerAmount} unit={unit} label="سعر المستهلك" />
    </div>
  );
}

function PriceLine({ kind, amount, unit, label }: {
  readonly kind: 'pharmacy' | 'consumer';
  readonly amount: string | null;
  readonly unit: 'ل.س' | '$';
  readonly label: string;
}): ReactElement {
  const formatted = amount === null ? null : unit === 'ل.س' ? formatSypAmount(amount) : formatGroupedDecimal(amount);
  const oldAmount = amount === null || unit !== 'ل.س' ? null : formatOldSypAmount(amount);
  const [anchor, setAnchor] = useState<OldPriceAnchor | null>(null);
  useEffect(() => {
    if (anchor === null) {
      return undefined;
    }
    const hide = (): void => setAnchor(null);
    window.addEventListener('scroll', hide, true);
    window.addEventListener('resize', hide);
    return () => {
      window.removeEventListener('scroll', hide, true);
      window.removeEventListener('resize', hide);
    };
  }, [anchor]);
  const showOldPrice = (element: HTMLElement): void => {
    if (oldAmount === null) {
      return;
    }
    setAnchor(readOldPriceAnchor(element));
  };
  const spoken = formatted === null ? `${label} غير محدد` : `${label} ${formatted} ${unit}`;
  return (
    <span
      className="price-line"
      aria-label={oldAmount === null ? spoken : `${spoken}، بالعملة القديمة ${oldAmount}`}
      onMouseEnter={(event) => showOldPrice(event.currentTarget)}
      onMouseLeave={() => setAnchor(null)}
    >
      <Icon name={kind === 'pharmacy' ? 'pharmacy' : 'user'} size={13} />
      {formatted === null ? <b>—</b> : (
        <span className="price-amount" dir="ltr">
          {unit === '$' && <small>$</small>}
          <b>{formatted}</b>
          {unit === 'ل.س' && <small>ل.س</small>}
        </span>
      )}
      {anchor !== null && oldAmount !== null ? createPortal(
        <span className={anchor.placeAbove ? 'old-price-tip' : 'old-price-tip is-below'} style={{ top: anchor.top, left: anchor.center }} role="tooltip">
          {oldAmount}
        </span>,
        document.body,
      ) : null}
    </span>
  );
}

interface OldPriceAnchor {
  readonly top: number;
  readonly center: number;
  readonly placeAbove: boolean;
}

function readOldPriceAnchor(element: HTMLElement): OldPriceAnchor {
  const rect = element.getBoundingClientRect();
  const placeAbove = rect.top > 72;
  return {
    top: placeAbove ? rect.top - 8 : rect.bottom + 8,
    center: rect.left + rect.width / 2,
    placeAbove,
  };
}

function ProductRow({ product, onOpen, onCategory, onStatus, onAvailability, onDelete }: {
  readonly product: ProductRecord;
  readonly onOpen: () => void;
  readonly onCategory: (category: ProductCategory) => void;
  readonly onStatus: (status: ProductStatus) => void;
  readonly onAvailability: (availability: ProductAvailability) => void;
  readonly onDelete: () => void;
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
      <td>
        <ProductPrices product={product} />
      </td>
      <td>{primary?.warehouseName ?? '—'}</td>
      <td className="numeric-cell cell-center">
        <b>{formatGroupedDecimal(primary?.availableQuantity ?? 0)}</b>
      </td>
      <td className="cell-center">{product.offerActive ? <Badge tone="amber">عرض فعّال</Badge> : <span className="muted-dash">—</span>}</td>
      <td className="cell-center">
        <span className="row-actions">
          <button type="button" className="icon-action" aria-label="فتح المنتج" onClick={onOpen}>
            <Icon name="arrow" />
          </button>
          <button type="button" className="icon-action danger-action" aria-label={`حذف ${product.name}`} onClick={onDelete}>
            <Icon name="trash" />
          </button>
        </span>
      </td>
    </tr>
  );
}
