import { useMemo, useState, type FormEvent, type ReactElement } from 'react';
import { createGovernorate, deleteGovernorate, listAreas, listGovernorates, renameGovernorate } from '@/api/admin-api-client';
import { describeAdminError } from '@/api/admin-api-error';
import type { AreaRecord, GovernorateRecord } from '@/api/api-types';
import { PageBanner, useLoad } from '@/catalog/page-state';
import { SortHeader, sortNamedCounts, type ColumnSort } from '@/catalog/sort-header';
import { useConfirm } from '@/components/confirm-dialog';
import { Field } from '@/components/field';
import { CatalogPage } from '@/shell/catalog-page';

/**
 * Adds, renames, and deletes governorates. A used governorate must name a replacement.
 */
export function GovernoratesPage(): ReactElement {
  const confirm = useConfirm();
  const governorates = useLoad('settings-governorates', listGovernorates, describeAdminError);
  const [name, setName] = useState('');
  const [drafts, setDrafts] = useState<Record<number, string>>({});
  const [errorMessage, setErrorMessage] = useState('');
  const [sort, setSort] = useState<ColumnSort | null>(null);
  const [target, setTarget] = useState<GovernorateRecord | null>(null);
  const [replacementGovernorateId, setReplacementGovernorateId] = useState('');
  const [replacementAreaId, setReplacementAreaId] = useState('');
  const replacementAreas = useLoad(
    replacementGovernorateId ? `replacement-areas-${replacementGovernorateId}` : 'replacement-areas-none',
    () => (replacementGovernorateId ? listAreas(Number(replacementGovernorateId)) : Promise.resolve([] as AreaRecord[])),
    describeAdminError,
  );
  const rows = useMemo(() => sortNamedCounts(governorates.data ?? [], sort), [governorates.data, sort]);
  const saveNew = (event: FormEvent<HTMLFormElement>): void => {
    event.preventDefault();
    const trimmed = name.trim();
    if (trimmed.length < 2) {
      setErrorMessage('اسم المحافظة حرفان على الأقل.');
      return;
    }
    void createGovernorate(trimmed)
      .then(() => {
        setName('');
        setErrorMessage('');
        governorates.reload();
      })
      .catch((error: unknown) => setErrorMessage(describeAdminError(error)));
  };
  const rename = (governorate: GovernorateRecord): void => {
    const nextName = (drafts[governorate.id] ?? governorate.name).trim();
    if (nextName.length < 2) {
      setErrorMessage('اسم المحافظة حرفان على الأقل.');
      return;
    }
    void renameGovernorate(governorate.id, nextName)
      .then(() => {
        setErrorMessage('');
        governorates.reload();
      })
      .catch((error: unknown) => setErrorMessage(describeAdminError(error)));
  };
  const askDelete = (governorate: GovernorateRecord): void => {
    if (governorate.pharmacyCount > 0) {
      setTarget(governorate);
      setReplacementGovernorateId('');
      setReplacementAreaId('');
      return;
    }
    void confirm({
      title: `حذف ${governorate.name}؟`,
      body: 'ستُحذف مناطق هذه المحافظة معها. لا توجد صيدلية تستخدمها.',
      confirmLabel: 'حذف',
      danger: true,
    }).then(async (accepted) => {
      if (!accepted) {
        return;
      }
      try {
        await deleteGovernorate(governorate.id);
        setErrorMessage('');
        governorates.reload();
      } catch (error) {
        setErrorMessage(describeAdminError(error));
      }
    });
  };
  const confirmReplacement = async (): Promise<void> => {
    if (!target || !replacementGovernorateId || !replacementAreaId) {
      setErrorMessage('اختر المحافظة البديلة ومنطقة منها.');
      return;
    }
    try {
      await deleteGovernorate(target.id, {
        replacementGovernorateId: Number(replacementGovernorateId),
        replacementAreaId: Number(replacementAreaId),
      });
      setTarget(null);
      setErrorMessage('');
      governorates.reload();
    } catch (error) {
      setErrorMessage(describeAdminError(error));
    }
  };
  const alternatives = rows.filter((governorate) => governorate.id !== target?.id);
  return (
    <CatalogPage crumb="الإعدادات / المحافظات" title="المحافظات" description="تظهر في تسجيل الصيدلية. الحذف مع وجود صيدليات يطلب محافظة ومنطقة بديلتين.">
      <PageBanner message={governorates.errorMessage || replacementAreas.errorMessage || errorMessage} onRetry={governorates.reload} />
      <form className="catalog-form-section settings-inline-form" onSubmit={saveNew}>
        <Field label="محافظة جديدة" required>
          <input value={name} onChange={(event) => setName(event.target.value)} />
        </Field>
        <button type="submit" className="ds-btn ds-primary">إضافة</button>
      </form>
      <div className="catalog-table-card simple-list-card">
        <table className="orders-table">
          <thead>
            <tr>
              <SortHeader label="المحافظة" column="name" sort={sort} onSort={setSort} />
              <SortHeader label="الصيدليات" column="pharmacyCount" sort={sort} onSort={setSort} align="center" firstDirection="desc" />
              <th className="cell-center">إجراء</th>
            </tr>
          </thead>
          <tbody>
            {rows.map((governorate) => (
              <tr key={governorate.id}>
                <td>
                  <input
                    value={drafts[governorate.id] ?? governorate.name}
                    onChange={(event) => setDrafts((current) => ({ ...current, [governorate.id]: event.target.value }))}
                  />
                </td>
                <td className="cell-center">{governorate.pharmacyCount}</td>
                <td className="cell-center pharmacy-actions">
                  <button type="button" className="status-switch enable" onClick={() => rename(governorate)}>حفظ</button>
                  <button type="button" className="status-switch" onClick={() => askDelete(governorate)}>حذف</button>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
      {target && (
        <div className="prototype-modal-backdrop">
          <section className="ds-dialog prototype-modal" role="dialog" aria-modal="true">
            <h3>حذف {target.name}</h3>
            <p>{target.pharmacyCount} صيدلية تستخدم هذه المحافظة. اختر المحافظة والمنطقة التي ستنتقل إليها.</p>
            <label className="field">
              <span>المحافظة البديلة</span>
              <select
                value={replacementGovernorateId}
                onChange={(event) => {
                  setReplacementGovernorateId(event.target.value);
                  setReplacementAreaId('');
                }}
              >
                <option value="">اختر المحافظة</option>
                {alternatives.map((governorate) => (
                  <option key={governorate.id} value={governorate.id}>{governorate.name}</option>
                ))}
              </select>
            </label>
            <label className="field">
              <span>المنطقة البديلة</span>
              <select value={replacementAreaId} onChange={(event) => setReplacementAreaId(event.target.value)} disabled={!replacementGovernorateId}>
                <option value="">اختر المنطقة</option>
                {(replacementAreas.data ?? []).map((area) => (
                  <option key={area.id} value={area.id}>{area.name}</option>
                ))}
              </select>
            </label>
            {alternatives.length === 0 && <p>أضف محافظة أخرى قبل حذف هذه.</p>}
            <div>
              <button type="button" className="ds-btn ds-secondary" onClick={() => setTarget(null)}>تراجع</button>
              <button type="button" className="ds-btn ds-danger" onClick={() => void confirmReplacement()}>نقل وحذف</button>
            </div>
          </section>
        </div>
      )}
    </CatalogPage>
  );
}
