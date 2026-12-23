import { useState, type FormEvent, type ReactElement } from 'react';
import { getOrderMinimum, replaceOrderMinimum } from '@/api/admin-api-client';
import { describeAdminError } from '@/api/admin-api-error';
import type { OrderMinimumItemRecord, ProductCategory } from '@/api/api-types';
import { PageBanner, useLoad } from '@/catalog/page-state';
import { Field } from '@/components/field';
import { formatDateTime, formatGroupedDecimal, formatSypAmount } from '@/format/format-value';
import { CatalogPage } from '@/shell/catalog-page';

const NON_NEGATIVE_MONEY = /^(?:0|[1-9]\d{0,12})(?:\.\d{1,2})?$/;

const CATEGORY_ORDER: readonly { readonly category: ProductCategory; readonly label: string }[] = [
  { category: 'NATIONAL_MEDICINE', label: 'الأدوية الوطنية' },
  { category: 'FOREIGN_MEDICINE', label: 'الأدوية الأجنبية' },
  { category: 'ACCESSORY', label: 'الإكسسوارات' },
];

interface FloorDraft {
  readonly minimumSyp: string;
  readonly minimumUsd: string;
}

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

function readItem(items: readonly OrderMinimumItemRecord[] | undefined, category: ProductCategory): OrderMinimumItemRecord | undefined {
  return items?.find((item) => item.category === category);
}

function latestUpdate(items: readonly OrderMinimumItemRecord[] | undefined): string | null {
  const stamps = (items ?? []).map((item) => item.updatedAt).filter((value): value is string => value !== null);
  if (stamps.length === 0) {
    return null;
  }
  return stamps.reduce((latest, value) => (value > latest ? value : latest));
}

/**
 * Syrian-pound and dollar floors each category invoice must exceed.
 */
export function OrderMinimumPage(): ReactElement {
  const minimum = useLoad('order-minimum', getOrderMinimum, describeAdminError);
  const [drafts, setDrafts] = useState<Partial<Record<ProductCategory, FloorDraft>>>({});
  const [errorMessage, setErrorMessage] = useState('');
  const [isSaving, setIsSaving] = useState(false);
  const save = (event: FormEvent<HTMLFormElement>): void => {
    event.preventDefault();
    const items = CATEGORY_ORDER.map((entry) => {
      const saved = readItem(minimum.data?.items, entry.category);
      const draft = drafts[entry.category];
      const minimumSyp = normalizeFloor(draft?.minimumSyp ?? saved?.minimumSyp ?? '');
      const minimumUsd = normalizeFloor(draft?.minimumUsd ?? saved?.minimumUsd ?? '');
      return minimumSyp && minimumUsd ? { category: entry.category, minimumSyp, minimumUsd } : null;
    });
    if (items.some((item) => item === null)) {
      setErrorMessage('أدخل حداً صفراً أو أكبر لكل عملة ولكل نوع فاتورة، وبحد أقصى خانتين عشريتين.');
      return;
    }
    setIsSaving(true);
    setErrorMessage('');
    void replaceOrderMinimum({ items: items.filter((item): item is NonNullable<typeof item> => item !== null) })
      .then(() => {
        setDrafts({});
        minimum.reload();
      })
      .catch((error: unknown) => {
        setErrorMessage(describeAdminError(error));
      })
      .finally(() => {
        setIsSaving(false);
      });
  };
  const updatedAt = latestUpdate(minimum.data?.items);
  return (
    <CatalogPage
      crumb="الإعدادات / حد الطلب"
      title="حد الطلب"
      description="لكل فاتورة حدها: وطنية، أجنبية، وإكسسوارات. تُقبل الفاتورة إذا تجاوزت حدها بالليرة أو حدها بالدولار. الصفر يعني أن أي مبلغ بهذه العملة يكفي."
    >
      <PageBanner message={minimum.errorMessage || errorMessage} onRetry={minimum.reload} />
      <form className="minimum-board" onSubmit={save}>
        {CATEGORY_ORDER.map((entry) => {
          const saved = readItem(minimum.data?.items, entry.category);
          const draft = drafts[entry.category];
          const sypValue = draft?.minimumSyp ?? saved?.minimumSyp ?? '';
          const usdValue = draft?.minimumUsd ?? saved?.minimumUsd ?? '';
          return (
            <section key={entry.category} className="minimum-card">
              <header>
                <span>فاتورة {entry.label}</span>
                <strong>{saved ? <>{formatSypAmount(saved.minimumSyp)} <small>ل.س</small></> : '—'}</strong>
                <i>أو</i>
                <strong>{saved ? <>{formatGroupedDecimal(saved.minimumUsd)} <small>USD</small></> : '—'}</strong>
              </header>
              <Field label="الحد بالليرة السورية" required>
                <span className="currency-input">
                  <i>ل.س</i>
                  <input
                    value={sypValue}
                    onChange={(event) => setDrafts((current) => ({ ...current, [entry.category]: { minimumSyp: event.target.value, minimumUsd: usdValue } }))}
                    inputMode="decimal"
                  />
                </span>
              </Field>
              <Field label="الحد بالدولار" required>
                <span className="currency-input">
                  <i>USD</i>
                  <input
                    value={usdValue}
                    onChange={(event) => setDrafts((current) => ({ ...current, [entry.category]: { minimumSyp: sypValue, minimumUsd: event.target.value } }))}
                    inputMode="decimal"
                  />
                </span>
              </Field>
            </section>
          );
        })}
        <div className="minimum-actions">
          <p>{updatedAt ? `آخر تحديث: ${formatDateTime(updatedAt)}` : 'لم يُحفظ حد بعد. أي مبلغ أكبر من صفر يكفي.'}</p>
          <button type="submit" className="ds-btn ds-primary" disabled={isSaving || minimum.isLoading}>
            حفظ الحدود
          </button>
        </div>
      </form>
    </CatalogPage>
  );
}
