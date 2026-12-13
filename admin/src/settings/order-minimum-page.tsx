import { useState, type FormEvent, type ReactElement } from 'react';
import { getOrderMinimum, replaceOrderMinimum } from '@/api/admin-api-client';
import { describeAdminError } from '@/api/admin-api-error';
import { PageBanner, useLoad } from '@/catalog/page-state';
import { Field } from '@/components/field';
import { formatDateTime, formatGroupedDecimal, formatSypAmount } from '@/format/format-value';
import { CatalogPage } from '@/shell/catalog-page';

const NON_NEGATIVE_MONEY = /^(?:0|[1-9]\d{0,12})(?:\.\d{1,2})?$/;

/**
 * Accepts zero. A zero floor means any positive amount in that currency is enough.
 */
function normalizeFloor(value: string): string | null {
  const normalized = value.replace(/,/g, '').trim();
  if (!NON_NEGATIVE_MONEY.test(normalized)) {
    return null;
  }
  return normalized;
}

/**
 * Syrian-pound and dollar floors a pharmacy order must exceed.
 */
export function OrderMinimumPage(): ReactElement {
  const minimum = useLoad('order-minimum', getOrderMinimum, describeAdminError);
  const [sypDraft, setSypDraft] = useState<string | null>(null);
  const [usdDraft, setUsdDraft] = useState<string | null>(null);
  const [errorMessage, setErrorMessage] = useState('');
  const [isSaving, setIsSaving] = useState(false);
  const sypValue = sypDraft ?? minimum.data?.minimumSyp ?? '';
  const usdValue = usdDraft ?? minimum.data?.minimumUsd ?? '';
  const save = (event: FormEvent<HTMLFormElement>): void => {
    event.preventDefault();
    const minimumSyp = normalizeFloor(sypValue);
    const minimumUsd = normalizeFloor(usdValue);
    if (!minimumSyp || !minimumUsd) {
      setErrorMessage('أدخل حداً صفراً أو أكبر لكل عملة، وبحد أقصى خانتين عشريتين.');
      return;
    }
    setIsSaving(true);
    setErrorMessage('');
    void replaceOrderMinimum({ minimumSyp, minimumUsd })
      .then(() => {
        setSypDraft(null);
        setUsdDraft(null);
        minimum.reload();
      })
      .catch((error: unknown) => {
        setErrorMessage(describeAdminError(error));
      })
      .finally(() => {
        setIsSaving(false);
      });
  };
  return (
    <CatalogPage
      crumb="الإعدادات / حد الطلب"
      title="حد الطلب"
      description="يُقبل الطلب إذا تجاوزت قيمته الحد بالليرة أو الحد بالدولار. الصفر يعني أن أي مبلغ بهذه العملة يكفي."
    >
      <PageBanner message={minimum.errorMessage || errorMessage} onRetry={minimum.reload} />
      <div className="exchange-layout">
        <section className="rate-card">
          <span>الحد الحالي</span>
          <div>
            <strong>{minimum.data ? <>{formatSypAmount(minimum.data.minimumSyp)} <small>ل.س</small></> : '—'}</strong>
            <i>أو</i>
            <strong>{minimum.data ? <>{formatGroupedDecimal(minimum.data.minimumUsd)} <small>USD</small></> : '—'}</strong>
          </div>
          <p>{minimum.data?.updatedAt ? `آخر تحديث: ${formatDateTime(minimum.data.updatedAt)}` : 'لم يُحفظ حد بعد. أي مبلغ أكبر من صفر يكفي.'}</p>
        </section>
        <form className="catalog-form-section rate-form" onSubmit={save}>
          <Field label="الحد بالليرة السورية" required>
            <span className="currency-input">
              <i>ل.س</i>
              <input value={sypValue} onChange={(event) => setSypDraft(event.target.value)} inputMode="decimal" />
            </span>
          </Field>
          <Field label="الحد بالدولار" required>
            <span className="currency-input">
              <i>USD</i>
              <input value={usdValue} onChange={(event) => setUsdDraft(event.target.value)} inputMode="decimal" />
            </span>
          </Field>
          <button type="submit" className="ds-btn ds-primary" disabled={isSaving || minimum.isLoading}>
            حفظ الحد
          </button>
        </form>
      </div>
    </CatalogPage>
  );
}
