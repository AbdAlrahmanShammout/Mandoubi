import { useState, type FormEvent, type ReactElement } from 'react';
import { Link, useNavigate, useParams } from 'react-router-dom';
import { createWarehouse, deleteWarehouse, getWarehouse, listWarehouseProducts, updateWarehouse } from '@/api/admin-api-client';
import { describeAdminError } from '@/api/admin-api-error';
import { PageBanner, useLoad } from '@/catalog/page-state';
import { Badge } from '@/components/badge';
import { useConfirm } from '@/components/confirm-dialog';
import { Field } from '@/components/field';
import { Icon } from '@/components/icon';
import { SectionTitle } from '@/components/section-title';
import { formatGroupedDecimal } from '@/format/format-value';
import { CatalogPage } from '@/shell/catalog-page';

/**
 * Creates or edits a warehouse and lists the products stored in it.
 */
export function WarehouseFormPage(): ReactElement {
  const params = useParams();
  const navigate = useNavigate();
  const confirm = useConfirm();
  const isCreate = params.warehouseId === undefined;
  const warehouseId = Number(params.warehouseId);
  const warehouse = useLoad(isCreate ? 'new-warehouse' : `warehouse-${warehouseId}`, () => (isCreate ? Promise.resolve(null) : getWarehouse(warehouseId)), describeAdminError);
  const products = useLoad(isCreate ? 'new-warehouse-products' : `warehouse-products-${warehouseId}`, () => (isCreate ? Promise.resolve([]) : listWarehouseProducts(warehouseId)), describeAdminError);
  const [name, setName] = useState<string | null>(null);
  const [address, setAddress] = useState<string | null>(null);
  const [errorMessage, setErrorMessage] = useState('');
  const [isSaving, setIsSaving] = useState(false);
  const currentName = name ?? warehouse.data?.name ?? '';
  const currentAddress = address ?? warehouse.data?.address ?? '';
  const save = (event: FormEvent<HTMLFormElement>): void => {
    event.preventDefault();
    if (currentName.trim().length < 2 || currentAddress.trim().length < 2) {
      setErrorMessage('الاسم والعنوان مطلوبان، وكل منهما حرفان على الأقل.');
      return;
    }
    setIsSaving(true);
    setErrorMessage('');
    const input = { name: currentName.trim(), address: currentAddress.trim() };
    const request = isCreate ? createWarehouse(input) : updateWarehouse(warehouseId, input);
    void request
      .then((saved) => navigate(`/warehouses/${saved.id}`, { replace: isCreate }))
      .catch((error: unknown) => setErrorMessage(describeAdminError(error)))
      .finally(() => setIsSaving(false));
  };
  const removeWarehouse = (): void => {
    void confirm({
      title: `حذف ${currentName || 'المستودع'}؟`,
      body: 'يُحذف المستودع إذا لم يكن فيه منتجات ولم يرتبط بأي فاتورة.',
      confirmLabel: 'حذف',
      danger: true,
    }).then(async (accepted) => {
      if (!accepted) {
        return;
      }
      try {
        await deleteWarehouse(warehouseId);
        navigate('/warehouses');
      } catch (error) {
        setErrorMessage(describeAdminError(error));
      }
    });
  };
  return (
    <CatalogPage crumb="الكتالوج / المستودعات" title={isCreate ? 'إضافة مستودع' : currentName || 'المستودع'} description="إنشاء المستودع وتعديل بياناته وعرض منتجاته." actionTo="/warehouses" actionKind="back">
      <PageBanner message={warehouse.errorMessage || products.errorMessage || errorMessage} onRetry={warehouse.reload} />
      <div className="entity-form-layout">
        <form className="catalog-form-section entity-form-card" onSubmit={save}>
          <SectionTitle index="01" title="بيانات المستودع" note="النموذج نفسه للإنشاء والتعديل" />
          <Field label="اسم المستودع" required>
            <input value={currentName} onChange={(event) => setName(event.target.value)} />
          </Field>
          <label className="field">
            <span>
              العنوان <b>*</b>
            </span>
            <textarea value={currentAddress} onChange={(event) => setAddress(event.target.value)} />
          </label>
          <div>
            <Link className="ds-btn ds-secondary" to="/warehouses">
              إلغاء
            </Link>
            <button type="submit" className="ds-btn ds-primary" disabled={isSaving}>
              حفظ المستودع
            </button>
            {!isCreate && (
              <button type="button" className="ds-btn ds-danger" disabled={isSaving} onClick={removeWarehouse}>
                حذف المستودع
              </button>
            )}
          </div>
          <p>يمكن حذف المستودع إذا لم يكن فيه منتجات ولم يرتبط بأي فاتورة.</p>
        </form>
        {!isCreate && (
          <section className="catalog-table-card entity-products">
            <div className="catalog-table-meta">
              <span>منتجات المستودع</span>
              <small>{products.data?.length ?? 0} منتج</small>
            </div>
            <table className="orders-table">
              <thead>
                <tr>
                  <th>المنتج</th>
                  <th>الباركود</th>
                  <th className="cell-center">الكمية</th>
                  <th className="cell-center">أساسي لهذا المنتج</th>
                  <th className="cell-center" />
                </tr>
              </thead>
              <tbody>
                {(products.data ?? []).map((product) => (
                  <tr key={product.productId}>
                    <td>
                      <b>{product.productName}</b>
                    </td>
                    <td>
                      <span className="barcode">{product.barcode}</span>
                    </td>
                    <td className="numeric-cell cell-center">
                      <b>{formatGroupedDecimal(product.quantity)}</b>
                    </td>
                    <td className="cell-center">{product.isPrimary ? <Badge tone="green">المستودع الأساسي</Badge> : <span className="muted-dash">—</span>}</td>
                    <td className="cell-center">
                      <button type="button" className="icon-action" aria-label="فتح المنتج" onClick={() => navigate(`/products/${product.productId}`)}>
                        <Icon name="arrow" />
                      </button>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
            {products.data && products.data.length === 0 && (
              <div className="ds-empty">
                <b>لا توجد منتجات في هذا المستودع</b>
                <p>تظهر المنتجات هنا بعد ربطها من نموذج المنتج.</p>
              </div>
            )}
          </section>
        )}
      </div>
    </CatalogPage>
  );
}
