import { useState, type FormEvent, type ReactElement } from 'react';
import { Link, useNavigate, useParams } from 'react-router-dom';
import { createPharmacy, getPharmacy, listAreas, listGovernorates, updatePharmacy } from '@/api/admin-api-client';
import { describeAdminError } from '@/api/admin-api-error';
import type { PharmacyRecord } from '@/api/api-types';
import { PageBanner, useLoad } from '@/catalog/page-state';
import { Field } from '@/components/field';
import { MobileNumberField } from '@/components/mobile-number-field';
import { fromSyrianMobile, isCompleteLocalMobile, toSyrianMobile } from '@/components/syrian-mobile';
import { SectionTitle } from '@/components/section-title';
import { CatalogPage } from '@/shell/catalog-page';

const ADDRESS_HINT = 'مثال: بناء الشام، طابق ٢، جانب صيدلية النور، شارع بغداد';

interface PharmacyDraft {
  readonly name: string;
  readonly licenseHolderName: string;
  readonly governorateId: string;
  readonly areaId: string;
  readonly addressDetail: string;
  readonly localMobile: string;
  readonly password: string;
}

const EMPTY_DRAFT: PharmacyDraft = {
  name: '',
  licenseHolderName: '',
  governorateId: '',
  areaId: '',
  addressDetail: '',
  localMobile: '',
  password: '',
};

/**
 * Opens an active pharmacy, or replaces the profile and password of an existing one.
 */
export function PharmacyFormPage(): ReactElement {
  const params = useParams();
  const navigate = useNavigate();
  const isCreate = params.pharmacyId === undefined;
  const pharmacyId = Number(params.pharmacyId);
  const governorates = useLoad('governorates', listGovernorates, describeAdminError);
  const loaded = useLoad(
    isCreate ? 'new-pharmacy' : `pharmacy-${pharmacyId}`,
    () => (isCreate ? Promise.resolve(null) : getPharmacy(pharmacyId)),
    describeAdminError,
  );
  const [draft, setDraft] = useState<PharmacyDraft | null>(null);
  const [errorMessage, setErrorMessage] = useState('');
  const [isSaving, setIsSaving] = useState(false);
  const values = draft ?? draftFromPharmacy(loaded.data);
  const areas = useLoad(
    values.governorateId ? `pharmacy-areas-${values.governorateId}` : 'pharmacy-areas-none',
    () => (values.governorateId ? listAreas(Number(values.governorateId)) : Promise.resolve([])),
    describeAdminError,
  );
  const save = (event: FormEvent<HTMLFormElement>): void => {
    event.preventDefault();
    const failure = validatePharmacyDraft(values, isCreate);
    if (failure) {
      setErrorMessage(failure);
      return;
    }
    setIsSaving(true);
    setErrorMessage('');
    const body = pharmacyBody(values);
    const request = isCreate ? createPharmacy({ ...body, password: values.password }) : updatePharmacy(pharmacyId, body);
    void request
      .then(() => navigate('/pharmacies'))
      .catch((error: unknown) => setErrorMessage(describeAdminError(error)))
      .finally(() => setIsSaving(false));
  };
  return (
    <CatalogPage
      crumb={isCreate ? 'الصيدليات / جديد' : 'الصيدليات / تعديل'}
      title={isCreate ? 'صيدلية جديدة' : values.name || 'تعديل الصيدلية'}
      description={isCreate ? 'هذا الحساب يصبح فعّالاً مباشرة لأن المسؤول هو من ينشئه.' : 'تعديل بيانات الصيدلية ورقم الدخول. اترك كلمة المرور فارغة للإبقاء على الحالية.'}
      actionTo="/pharmacies"
      actionKind="back"
    >
      <PageBanner message={governorates.errorMessage || areas.errorMessage || loaded.errorMessage || errorMessage} onRetry={governorates.reload} />
      <form className="catalog-form-section" onSubmit={save}>
        <SectionTitle index="01" title="بيانات الصيدلية" note="العنوان ثلاثة أقسام: محافظة، منطقة، ثم التفصيل" />
        <Field label="اسم الصيدلية" required>
          <input value={values.name} onChange={(event) => setDraft({ ...values, name: event.target.value })} />
        </Field>
        <Field label="اسم صاحب الترخيص" required>
          <input value={values.licenseHolderName} onChange={(event) => setDraft({ ...values, licenseHolderName: event.target.value })} />
        </Field>
        <Field label="المحافظة" required>
          <select
            value={values.governorateId}
            onChange={(event) => setDraft({ ...values, governorateId: event.target.value, areaId: '' })}
          >
            <option value="">اختر المحافظة</option>
            {(governorates.data ?? []).map((governorate) => (
              <option key={governorate.id} value={governorate.id}>{governorate.name}</option>
            ))}
          </select>
        </Field>
        <Field label="المنطقة" required>
          <select value={values.areaId} onChange={(event) => setDraft({ ...values, areaId: event.target.value })} disabled={!values.governorateId}>
            <option value="">{values.governorateId ? 'اختر المنطقة' : 'اختر المحافظة أولاً'}</option>
            {(areas.data ?? []).map((area) => (
              <option key={area.id} value={area.id}>{area.name}</option>
            ))}
          </select>
        </Field>
        <Field label="العنوان بالتفصيل" required>
          <input value={values.addressDetail} onChange={(event) => setDraft({ ...values, addressDetail: event.target.value })} placeholder={ADDRESS_HINT} />
          <small className="field-hint">{ADDRESS_HINT}</small>
        </Field>
        <Field label="رقم الموبايل" required>
          <MobileNumberField value={values.localMobile} onChange={(localMobile) => setDraft({ ...values, localMobile })} autoComplete="off" />
        </Field>
        <Field label="كلمة المرور" required={isCreate}>
          <input type="password" value={values.password} onChange={(event) => setDraft({ ...values, password: event.target.value })} autoComplete="new-password" placeholder={isCreate ? undefined : 'اتركها فارغة للإبقاء على الحالية'} />
        </Field>
        <div className="entity-form-actions">
          <Link className="ds-btn ds-secondary" to="/pharmacies">إلغاء</Link>
          <button type="submit" className="ds-btn ds-primary" disabled={isSaving || (!isCreate && !loaded.data)}>حفظ الحساب</button>
        </div>
      </form>
    </CatalogPage>
  );
}

function draftFromPharmacy(pharmacy: PharmacyRecord | null): PharmacyDraft {
  if (!pharmacy) {
    return EMPTY_DRAFT;
  }
  return {
    name: pharmacy.name,
    licenseHolderName: pharmacy.licenseHolderName,
    governorateId: String(pharmacy.governorateId),
    areaId: String(pharmacy.areaId),
    addressDetail: pharmacy.addressDetail,
    localMobile: fromSyrianMobile(pharmacy.mobileNumber),
    password: '',
  };
}

function validatePharmacyDraft(values: PharmacyDraft, isCreate: boolean): string {
  if (values.name.trim().length < 2 || values.licenseHolderName.trim().length < 2 || values.addressDetail.trim().length < 2) {
    return 'أكمل الاسم وصاحب الترخيص والعنوان بالتفصيل.';
  }
  if (!values.governorateId || !values.areaId) {
    return 'اختر المحافظة والمنطقة.';
  }
  if (!isCompleteLocalMobile(values.localMobile)) {
    return 'رقم الموبايل ثماني خانات بعد 09.';
  }
  if (isCreate && (values.password.length < 8 || values.password.length > 128)) {
    return 'كلمة المرور من 8 إلى 128 حرفاً.';
  }
  if (!isCreate && values.password.length > 0 && (values.password.length < 8 || values.password.length > 128)) {
    return 'كلمة المرور الجديدة من 8 إلى 128 حرفاً، أو اتركها فارغة.';
  }
  return '';
}

function pharmacyBody(values: PharmacyDraft): {
  readonly name: string;
  readonly licenseHolderName: string;
  readonly mobileNumber: string;
  readonly governorateId: number;
  readonly areaId: number;
  readonly addressDetail: string;
  readonly password?: string;
} {
  const password = values.password.length > 0 ? values.password : undefined;
  return {
    name: values.name.trim(),
    licenseHolderName: values.licenseHolderName.trim(),
    mobileNumber: toSyrianMobile(values.localMobile),
    governorateId: Number(values.governorateId),
    areaId: Number(values.areaId),
    addressDetail: values.addressDetail.trim(),
    ...(password === undefined ? {} : { password }),
  };
}
