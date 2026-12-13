import { useState, type FormEvent, type ReactElement } from 'react';
import { useNavigate } from 'react-router-dom';
import { createPharmacy, listAreas, listGovernorates } from '@/api/admin-api-client';
import { describeAdminError } from '@/api/admin-api-error';
import { PageBanner, useLoad } from '@/catalog/page-state';
import { Field } from '@/components/field';
import { MobileNumberField } from '@/components/mobile-number-field';
import { isCompleteLocalMobile, toSyrianMobile } from '@/components/syrian-mobile';
import { SectionTitle } from '@/components/section-title';
import { CatalogPage } from '@/shell/catalog-page';

const ADDRESS_HINT = 'مثال: بناء الشام، طابق ٢، جانب صيدلية النور، شارع بغداد';

/**
 * Opens an active pharmacy. Applications from the app stay pending instead.
 */
export function PharmacyFormPage(): ReactElement {
  const navigate = useNavigate();
  const governorates = useLoad('governorates', listGovernorates, describeAdminError);
  const [name, setName] = useState('');
  const [licenseHolderName, setLicenseHolderName] = useState('');
  const [governorateId, setGovernorateId] = useState('');
  const [areaId, setAreaId] = useState('');
  const [addressDetail, setAddressDetail] = useState('');
  const [localMobile, setLocalMobile] = useState('');
  const [password, setPassword] = useState('');
  const [errorMessage, setErrorMessage] = useState('');
  const [isSaving, setIsSaving] = useState(false);
  const areas = useLoad(
    governorateId ? `pharmacy-areas-${governorateId}` : 'pharmacy-areas-none',
    () => (governorateId ? listAreas(Number(governorateId)) : Promise.resolve([])),
    describeAdminError,
  );
  const save = (event: FormEvent<HTMLFormElement>): void => {
    event.preventDefault();
    const trimmedName = name.trim();
    const trimmedHolder = licenseHolderName.trim();
    const trimmedAddress = addressDetail.trim();
    if (trimmedName.length < 2 || trimmedHolder.length < 2 || trimmedAddress.length < 2) {
      setErrorMessage('أكمل الاسم وصاحب الترخيص والعنوان بالتفصيل.');
      return;
    }
    if (!governorateId || !areaId) {
      setErrorMessage('اختر المحافظة والمنطقة.');
      return;
    }
    if (!isCompleteLocalMobile(localMobile) || password.length < 8 || password.length > 128) {
      setErrorMessage('رقم الموبايل ثماني خانات بعد 09، وكلمة المرور من 8 إلى 128 حرفاً.');
      return;
    }
    setIsSaving(true);
    setErrorMessage('');
    void createPharmacy({
      name: trimmedName,
      licenseHolderName: trimmedHolder,
      mobileNumber: toSyrianMobile(localMobile),
      governorateId: Number(governorateId),
      areaId: Number(areaId),
      addressDetail: trimmedAddress,
      password,
    })
      .then(() => navigate('/pharmacies'))
      .catch((error: unknown) => setErrorMessage(describeAdminError(error)))
      .finally(() => setIsSaving(false));
  };
  return (
    <CatalogPage crumb="الصيدليات / جديد" title="صيدلية جديدة" description="هذا الحساب يصبح فعّالاً مباشرة لأن المسؤول هو من ينشئه.">
      <PageBanner message={governorates.errorMessage || areas.errorMessage || errorMessage} onRetry={governorates.reload} />
      <form className="catalog-form-section" onSubmit={save}>
        <SectionTitle index="01" title="بيانات الصيدلية" note="العنوان ثلاثة أقسام: محافظة، منطقة، ثم التفصيل" />
        <Field label="اسم الصيدلية" required>
          <input value={name} onChange={(event) => setName(event.target.value)} />
        </Field>
        <Field label="اسم صاحب الترخيص" required>
          <input value={licenseHolderName} onChange={(event) => setLicenseHolderName(event.target.value)} />
        </Field>
        <Field label="المحافظة" required>
          <select
            value={governorateId}
            onChange={(event) => {
              setGovernorateId(event.target.value);
              setAreaId('');
            }}
          >
            <option value="">اختر المحافظة</option>
            {(governorates.data ?? []).map((governorate) => (
              <option key={governorate.id} value={governorate.id}>{governorate.name}</option>
            ))}
          </select>
        </Field>
        <Field label="المنطقة" required>
          <select value={areaId} onChange={(event) => setAreaId(event.target.value)} disabled={!governorateId}>
            <option value="">{governorateId ? 'اختر المنطقة' : 'اختر المحافظة أولاً'}</option>
            {(areas.data ?? []).map((area) => (
              <option key={area.id} value={area.id}>{area.name}</option>
            ))}
          </select>
        </Field>
        <Field label="العنوان بالتفصيل" required>
          <input value={addressDetail} onChange={(event) => setAddressDetail(event.target.value)} placeholder={ADDRESS_HINT} />
          <small className="field-hint">{ADDRESS_HINT}</small>
        </Field>
        <Field label="رقم الموبايل" required>
          <MobileNumberField value={localMobile} onChange={setLocalMobile} autoComplete="off" />
        </Field>
        <Field label="كلمة المرور" required>
          <input type="password" value={password} onChange={(event) => setPassword(event.target.value)} autoComplete="new-password" />
        </Field>
        <button type="submit" className="ds-btn ds-primary" disabled={isSaving}>حفظ الحساب</button>
      </form>
    </CatalogPage>
  );
}
