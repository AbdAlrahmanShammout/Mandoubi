import { useState, type FormEvent, type ReactElement } from 'react';
import { createAdminAccount, listAdmins, updateAdminStatus } from '@/api/admin-api-client';
import { describeAdminError } from '@/api/admin-api-error';
import type { AdminUser } from '@/api/api-types';
import { PageBanner, useLoad } from '@/catalog/page-state';
import { useAdmin } from '@/auth/auth-provider';
import { Badge } from '@/components/badge';
import { useConfirm } from '@/components/confirm-dialog';
import { Field } from '@/components/field';
import { MobileNumberField } from '@/components/mobile-number-field';
import { isCompleteLocalMobile, toSyrianMobile } from '@/components/syrian-mobile';
import { formatDateTime } from '@/format/format-value';
import { CatalogPage } from '@/shell/catalog-page';

const PASSWORD_MIN_LENGTH = 8;
const PASSWORD_MAX_LENGTH = 128;

/**
 * Lists administrator sign-ins and adds another one.
 */
export function AdminsPage(): ReactElement {
  const { admin: currentAdmin } = useAdmin();
  const confirm = useConfirm();
  const admins = useLoad('settings-admins', listAdmins, describeAdminError);
  const [localMobile, setLocalMobile] = useState('');
  const [password, setPassword] = useState('');
  const [passwordAgain, setPasswordAgain] = useState('');
  const [errorMessage, setErrorMessage] = useState('');
  const [isSubmitting, setIsSubmitting] = useState(false);
  const saveNew = (event: FormEvent<HTMLFormElement>): void => {
    event.preventDefault();
    if (isSubmitting) {
      return;
    }
    const validationMessage = readAdminFormError(localMobile, password, passwordAgain);
    if (validationMessage) {
      setErrorMessage(validationMessage);
      return;
    }
    setIsSubmitting(true);
    void createAdminAccount({ mobileNumber: toSyrianMobile(localMobile), password })
      .then(() => {
        setLocalMobile('');
        setPassword('');
        setPasswordAgain('');
        setErrorMessage('');
        admins.reload();
      })
      .catch((error: unknown) => setErrorMessage(describeAdminError(error)))
      .finally(() => setIsSubmitting(false));
  };
  const changeStatus = (account: AdminUser, status: 'ACTIVE' | 'DISABLED'): void => {
    const isDisable = status === 'DISABLED';
    void confirm({
      title: isDisable ? 'إيقاف حساب الإدارة؟' : 'تفعيل حساب الإدارة؟',
      body: isDisable ? 'لن يستطيع هذا الرقم دخول لوحة التحكم.' : 'سيعود هذا الرقم قادراً على دخول لوحة التحكم.',
      confirmLabel: isDisable ? 'إيقاف' : 'تفعيل',
      danger: isDisable,
    }).then(async (accepted) => {
      if (!accepted) {
        return;
      }
      try {
        await updateAdminStatus(account.id, status);
        setErrorMessage('');
        admins.reload();
      } catch (error) {
        setErrorMessage(describeAdminError(error));
      }
    });
  };
  const rows = admins.data ?? [];
  return (
    <CatalogPage crumb="الإعدادات / حسابات الإدارة" title="حسابات الإدارة" description="كل رقم هنا يقدر يسجّل دخول بلوحة التحكم. كلمة المرور ما بتنعرض بعد الحفظ.">
      <PageBanner message={admins.errorMessage || errorMessage} onRetry={admins.reload} />
      <form className="catalog-form-section settings-inline-form admin-account-form" onSubmit={saveNew}>
        <Field label="رقم الموبايل" required>
          <MobileNumberField value={localMobile} onChange={setLocalMobile} autoComplete="off" />
        </Field>
        <Field label="كلمة المرور" required>
          <input type="password" value={password} autoComplete="new-password" onChange={(event) => setPassword(event.target.value)} />
        </Field>
        <Field label="تأكيد كلمة المرور" required>
          <input type="password" value={passwordAgain} autoComplete="new-password" onChange={(event) => setPasswordAgain(event.target.value)} />
        </Field>
        <button type="submit" className="ds-btn ds-primary" disabled={isSubmitting}>إضافة حساب</button>
      </form>
      <div className="catalog-table-card simple-list-card">
        <table className="orders-table">
          <thead>
            <tr>
              <th>الموبايل</th>
              <th className="cell-center">الحالة</th>
              <th>تاريخ الإضافة</th>
              <th className="cell-center">إجراء</th>
            </tr>
          </thead>
          <tbody>
            {rows.map((account) => (
              <AdminRow key={account.id} account={account} isCurrent={account.id === currentAdmin?.id} onStatus={changeStatus} />
            ))}
          </tbody>
        </table>
      </div>
    </CatalogPage>
  );
}

function readAdminFormError(localMobile: string, password: string, passwordAgain: string): string {
  if (!isCompleteLocalMobile(localMobile)) {
    return 'أدخل رقم الموبايل كاملاً.';
  }
  if (password.length < PASSWORD_MIN_LENGTH || password.length > PASSWORD_MAX_LENGTH) {
    return 'كلمة المرور من ٨ إلى ١٢٨ حرفاً.';
  }
  if (password !== passwordAgain) {
    return 'كلمتا المرور غير متطابقتين.';
  }
  return '';
}

function AdminRow({ account, isCurrent, onStatus }: {
  readonly account: AdminUser;
  readonly isCurrent: boolean;
  readonly onStatus: (account: AdminUser, status: 'ACTIVE' | 'DISABLED') => void;
}): ReactElement {
  const isActive = account.status === 'ACTIVE';
  return (
    <tr>
      <td dir="ltr">{account.mobileNumber}</td>
      <td className="cell-center">
        <Badge tone={isActive ? 'green' : 'neutral'}>{isActive ? 'فعّال' : 'متوقف'}</Badge>
      </td>
      <td>{formatDateTime(account.createdAt)}</td>
      <td className="cell-center pharmacy-actions">
        {isCurrent ? <span className="account-self">حسابك</span> : (
          <button type="button" className={isActive ? 'status-switch' : 'status-switch enable'} onClick={() => onStatus(account, isActive ? 'DISABLED' : 'ACTIVE')}>
            {isActive ? 'إيقاف' : 'تفعيل'}
          </button>
        )}
      </td>
    </tr>
  );
}
