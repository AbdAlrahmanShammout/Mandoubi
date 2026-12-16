import { useMemo, useState, type FormEvent, type ReactElement } from 'react';
import { createArea, deleteArea, listAreas, listGovernorates, renameArea } from '@/api/admin-api-client';
import { describeAdminError } from '@/api/admin-api-error';
import type { AreaRecord } from '@/api/api-types';
import { PageBanner, useLoad } from '@/catalog/page-state';
import { SortHeader, sortNamedCounts, type ColumnSort } from '@/catalog/sort-header';
import { useConfirm } from '@/components/confirm-dialog';
import { Field } from '@/components/field';
import { CatalogPage } from '@/shell/catalog-page';

/**
 * Adds, renames, and deletes the areas of one governorate.
 */
export function AreasPage(): ReactElement {
  const confirm = useConfirm();
  const governorates = useLoad('area-governorates', listGovernorates, describeAdminError);
  const [governorateId, setGovernorateId] = useState('');
  const [name, setName] = useState('');
  const [drafts, setDrafts] = useState<Record<number, string>>({});
  const [errorMessage, setErrorMessage] = useState('');
  const [sort, setSort] = useState<ColumnSort | null>(null);
  const [target, setTarget] = useState<AreaRecord | null>(null);
  const [replacementAreaId, setReplacementAreaId] = useState('');
  const areas = useLoad(
    governorateId ? `settings-areas-${governorateId}` : 'settings-areas-none',
    () => (governorateId ? listAreas(Number(governorateId)) : Promise.resolve([] as AreaRecord[])),
    describeAdminError,
  );
  const allAreas = useLoad(target ? 'all-areas-for-replacement' : 'all-areas-idle', () => (target ? listAreas() : Promise.resolve([] as AreaRecord[])), describeAdminError);
  const rows = useMemo(() => sortNamedCounts(areas.data ?? [], sort), [areas.data, sort]);
  const saveNew = (event: FormEvent<HTMLFormElement>): void => {
    event.preventDefault();
    const trimmed = name.trim();
    if (!governorateId) {
      setErrorMessage('اختر المحافظة أولاً.');
      return;
    }
    if (trimmed.length < 2) {
      setErrorMessage('اسم المنطقة حرفان على الأقل.');
      return;
    }
    void createArea(Number(governorateId), trimmed)
      .then(() => {
        setName('');
        setErrorMessage('');
        areas.reload();
      })
      .catch((error: unknown) => setErrorMessage(describeAdminError(error)));
  };
  const rename = (area: AreaRecord): void => {
    const nextName = (drafts[area.id] ?? area.name).trim();
    if (nextName.length < 2) {
      setErrorMessage('اسم المنطقة حرفان على الأقل.');
      return;
    }
    void renameArea(area.id, nextName)
      .then(() => {
        setErrorMessage('');
        areas.reload();
      })
      .catch((error: unknown) => setErrorMessage(describeAdminError(error)));
  };
  const askDelete = (area: AreaRecord): void => {
    if (area.pharmacyCount > 0) {
      setTarget(area);
      setReplacementAreaId('');
      return;
    }
    void confirm({
      title: `حذف ${area.name}؟`,
      body: 'لا توجد صيدلية تستخدم هذه المنطقة.',
      confirmLabel: 'حذف',
      danger: true,
    }).then(async (accepted) => {
      if (!accepted) {
        return;
      }
      try {
        await deleteArea(area.id);
        setErrorMessage('');
        areas.reload();
      } catch (error) {
        setErrorMessage(describeAdminError(error));
      }
    });
  };
  const confirmReplacement = async (): Promise<void> => {
    if (!target || !replacementAreaId) {
      setErrorMessage('اختر المنطقة البديلة.');
      return;
    }
    try {
      await deleteArea(target.id, Number(replacementAreaId));
      setTarget(null);
      setErrorMessage('');
      areas.reload();
      allAreas.reload();
    } catch (error) {
      setErrorMessage(describeAdminError(error));
    }
  };
  const alternatives = (allAreas.data ?? []).filter((area) => area.id !== target?.id);
  return (
    <CatalogPage crumb="الإعدادات / المناطق" title="المناطق" description="كل منطقة تتبع محافظة. الحذف مع وجود صيدليات يطلب منطقة بديلة.">
      <PageBanner message={governorates.errorMessage || areas.errorMessage || allAreas.errorMessage || errorMessage} onRetry={governorates.reload} />
      <form className="catalog-form-section settings-inline-form" onSubmit={saveNew}>
        <Field label="المحافظة" required>
          <select
            value={governorateId}
            onChange={(event) => {
              setGovernorateId(event.target.value);
              setDrafts({});
            }}
          >
            <option value="">اختر المحافظة</option>
            {(governorates.data ?? []).map((governorate) => (
              <option key={governorate.id} value={governorate.id}>{governorate.name}</option>
            ))}
          </select>
        </Field>
        <Field label="منطقة جديدة" required>
          <input value={name} onChange={(event) => setName(event.target.value)} disabled={!governorateId} />
        </Field>
        <button type="submit" className="ds-btn ds-primary" disabled={!governorateId}>إضافة</button>
      </form>
      <div className="catalog-table-card simple-list-card">
        <table className="orders-table">
          <thead>
            <tr>
              <SortHeader label="المنطقة" column="name" sort={sort} onSort={setSort} />
              <SortHeader label="الصيدليات" column="pharmacyCount" sort={sort} onSort={setSort} align="center" firstDirection="desc" />
              <th className="cell-center">إجراء</th>
            </tr>
          </thead>
          <tbody>
            {rows.map((area) => (
              <tr key={area.id}>
                <td>
                  <input
                    value={drafts[area.id] ?? area.name}
                    onChange={(event) => setDrafts((current) => ({ ...current, [area.id]: event.target.value }))}
                  />
                </td>
                <td className="cell-center">{area.pharmacyCount}</td>
                <td className="cell-center pharmacy-actions">
                  <button type="button" className="status-switch enable" onClick={() => rename(area)}>حفظ</button>
                  <button type="button" className="status-switch" onClick={() => askDelete(area)}>حذف</button>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
        {governorateId && !areas.isLoading && rows.length === 0 && (
          <div className="ds-empty">
            <b>لا توجد مناطق في هذه المحافظة</b>
            <p>أضف أول منطقة لتظهر في تسجيل الصيدلية.</p>
          </div>
        )}
      </div>
      {target && (
        <div className="prototype-modal-backdrop">
          <section className="ds-dialog prototype-modal" role="dialog" aria-modal="true">
            <h3>حذف {target.name}</h3>
            <p>{target.pharmacyCount} صيدلية تستخدم هذه المنطقة. ستنتقل إلى المنطقة البديلة ومحافظتها.</p>
            <label className="field">
              <span>المنطقة البديلة</span>
              <select value={replacementAreaId} onChange={(event) => setReplacementAreaId(event.target.value)}>
                <option value="">اختر المنطقة</option>
                {alternatives.map((area) => (
                  <option key={area.id} value={area.id}>{area.governorateName} — {area.name}</option>
                ))}
              </select>
            </label>
            {alternatives.length === 0 && <p>أضف منطقة أخرى قبل حذف هذه.</p>}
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
