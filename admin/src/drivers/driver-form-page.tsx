import { useState, type FormEvent, type ReactElement } from 'react';
import { Link, useNavigate, useParams } from 'react-router-dom';
import { createDriver, getDriver, updateDriver } from '@/api/admin-api-client';
import { describeAdminError } from '@/api/admin-api-error';
import type { DriverRecord } from '@/api/api-types';
import { PageBanner, useLoad } from '@/catalog/page-state';
import { Field } from '@/components/field';
import { MobileNumberField } from '@/components/mobile-number-field';
import { SectionTitle } from '@/components/section-title';
import { fromSyrianMobile, isCompleteLocalMobile, toSyrianMobile } from '@/components/syrian-mobile';
import { CatalogPage } from '@/shell/catalog-page';

interface DriverDraft {
  readonly name: string;
  readonly localMobile: string;
  readonly password: string;
}

const EMPTY_DRAFT: DriverDraft = { name: '', localMobile: '', password: '' };

/**
 * Opens an active driver, or replaces the name, mobile number, and password of an existing one.
 */
export function DriverFormPage(): ReactElement {
  const params = useParams();
  const navigate = useNavigate();
  const isCreate = params.driverId === undefined;
  const driverId = Number(params.driverId);
  const loaded = useLoad(
    isCreate ? 'new-driver' : `driver-${driverId}`,
    () => (isCreate ? Promise.resolve(null) : getDriver(driverId)),
    describeAdminError,
  );
  const [draft, setDraft] = useState<DriverDraft | null>(null);
  const [errorMessage, setErrorMessage] = useState('');
  const [isSaving, setIsSaving] = useState(false);
  const values = draft ?? draftFromDriver(loaded.data);
  const save = (event: FormEvent<HTMLFormElement>): void => {
    event.preventDefault();
    const failure = validateDriverDraft(values, isCreate);
    if (failure) {
      setErrorMessage(failure);
      return;
    }
    setIsSaving(true);
    setErrorMessage('');
    const body = driverBody(values, isCreate);
    const request = isCreate ? createDriver({ ...body, password: values.password }) : updateDriver(driverId, body);
    void request
      .then(() => navigate('/drivers'))
      .catch((error: unknown) => setErrorMessage(describeAdminError(error)))
      .finally(() => setIsSaving(false));
  };
  return (
    <CatalogPage
      crumb={isCreate ? 'السائقون / جديد' : 'السائقون / تعديل'}
      title={isCreate ? 'سائق جديد' : values.name || 'تعديل السائق'}
      description={isCreate ? 'هذا الحساب يصبح فعّالاً مباشرة، ويسجّل الدخول في تطبيق السائق بنفس رقم الموبايل.' : 'تعديل الاسم ورقم الدخول. اترك كلمة المرور فارغة للإبقاء على الحالية.'}
      actionTo="/drivers"
      actionKind="back"
    >
      <PageBanner message={loaded.errorMessage || errorMessage} onRetry={loaded.reload} />
      <form className="catalog-form-section" onSubmit={save}>
        <SectionTitle index="01" title="بيانات السائق" note="الاسم يظهر عند إسناد الطلب" />
        <Field label="اسم السائق" required>
          <input value={values.name} onChange={(event) => setDraft({ ...values, name: event.target.value })} />
        </Field>
        <Field label="رقم الموبايل" required>
          <MobileNumberField value={values.localMobile} onChange={(localMobile) => setDraft({ ...values, localMobile })} autoComplete="off" />
        </Field>
        <Field label="كلمة المرور" required={isCreate}>
          <input type="password" value={values.password} onChange={(event) => setDraft({ ...values, password: event.target.value })} autoComplete="new-password" placeholder={isCreate ? undefined : 'اتركها فارغة للإبقاء على الحالية'} />
        </Field>
        <div className="entity-form-actions">
          <Link className="ds-btn ds-secondary" to="/drivers">إلغاء</Link>
          <button type="submit" className="ds-btn ds-primary" disabled={isSaving || (!isCreate && !loaded.data)}>حفظ الحساب</button>
        </div>
      </form>
    </CatalogPage>
  );
}

function draftFromDriver(driver: DriverRecord | null): DriverDraft {
  if (!driver) {
    return EMPTY_DRAFT;
  }
  return { name: driver.name, localMobile: fromSyrianMobile(driver.mobileNumber), password: '' };
}

function validateDriverDraft(values: DriverDraft, isCreate: boolean): string {
  if (values.name.trim().length < 2) {
    return 'اكتب اسم السائق.';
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

function driverBody(values: DriverDraft, isCreate: boolean): { readonly name: string; readonly mobileNumber: string; readonly password?: string } {
  const password = values.password.length > 0 ? values.password : undefined;
  return {
    name: values.name.trim(),
    mobileNumber: toSyrianMobile(values.localMobile),
    ...(isCreate || password === undefined ? {} : { password }),
  };
}
