import { useState, type FormEvent, type ReactElement } from 'react';
import { assignDelivery, returnInvoice, searchDrivers } from '@/api/admin-api-client';
import { describeAdminError } from '@/api/admin-api-error';
import type { InvoiceRecord } from '@/api/api-types';
import { PartyField, type PartyChoice } from '@/accounts/party-field';
import { useConfirm } from '@/components/confirm-dialog';

interface InvoiceDispatchProps {
  readonly invoice: InvoiceRecord;
  readonly onChanged: () => void;
}

/**
 * Assigns an invoice or returns it, using the admin delivery and return controllers.
 */
export function InvoiceDispatch({ invoice, onChanged }: InvoiceDispatchProps): ReactElement | null {
  if (invoice.status === 'APPROVED' || invoice.status === 'RETURNED_TO_WAREHOUSE') {
    return <AssignForm invoice={invoice} onChanged={onChanged} />;
  }
  if (invoice.status === 'NOT_DELIVERED' || invoice.status === 'DELIVERED_UNPAID') {
    return <ReturnAction invoice={invoice} onChanged={onChanged} />;
  }
  return <p className="invoice-status-note">{idleNote(invoice.status)}</p>;
}

function AssignForm({ invoice, onChanged }: InvoiceDispatchProps): ReactElement {
  const confirm = useConfirm();
  const [driver, setDriver] = useState<PartyChoice | null>(null);
  const [errorMessage, setErrorMessage] = useState('');
  const [isSaving, setIsSaving] = useState(false);
  const sendAgain = invoice.status === 'RETURNED_TO_WAREHOUSE';
  const submit = async (event: FormEvent<HTMLFormElement>): Promise<void> => {
    event.preventDefault();
    if (!driver) {
      setErrorMessage('ابحث عن السائق بالاسم أو رقم الموبايل، ثم اختره.');
      return;
    }
    setIsSaving(true);
    setErrorMessage('');
    try {
      const accepted = await confirm({
        title: sendAgain ? 'إرسال الفاتورة للتسليم مرة أخرى؟' : 'إسناد الفاتورة لهذا السائق؟',
        body: sendAgain ? `ستُحجز الكمية مرة أخرى وتخرج الفاتورة مع ${driver.name}. لا تُنشأ فاتورة جديدة.` : `ستُسند إلى ${driver.name} ولا يمكنه رفض المهمة أو تحويلها.`,
        confirmLabel: sendAgain ? 'إرسال للتسليم' : 'إسناد',
      });
      if (!accepted) {
        return;
      }
      await assignDelivery(invoice.id, driver.id);
      onChanged();
    } catch (error) {
      setErrorMessage(describeAdminError(error));
    } finally {
      setIsSaving(false);
    }
  };
  return (
    <form className="driver-assignment party-assignment" onSubmit={(event) => void submit(event)}>
      <PartyField
        kind={`assign-${invoice.id}`}
        label="السائق"
        placeholder="الاسم أو رقم الموبايل"
        selected={driver}
        onSelect={setDriver}
        load={loadActiveDrivers}
      />
      <button type="submit" className="ds-btn ds-primary" disabled={isSaving}>
        {sendAgain ? 'إرسال للتسليم' : 'إسناد لسائق'}
      </button>
      {errorMessage && <p className="form-error invoice-action-error">{errorMessage}</p>}
    </form>
  );
}

async function loadActiveDrivers(search: string): Promise<readonly PartyChoice[]> {
  const page = await searchDrivers({ search, status: 'ACTIVE', limit: 8, offset: 0 });
  return page.items.map((driver) => ({
    id: driver.id,
    name: driver.name,
    mobileNumber: driver.mobileNumber,
    detail: '',
    status: driver.status,
  }));
}

function ReturnAction({ invoice, onChanged }: InvoiceDispatchProps): ReactElement {
  const confirm = useConfirm();
  const [errorMessage, setErrorMessage] = useState('');
  const [isSaving, setIsSaving] = useState(false);
  const submit = async (): Promise<void> => {
    const accepted = await confirm({
      title: 'إرجاع الفاتورة إلى المستودع؟',
      body: 'تتغير كمية المستودع المسجّل على الفاتورة مرة واحدة. لا يمكن تسجيل الإرجاع نفسه مرتين.',
      confirmLabel: 'إرجاع للمستودع',
      danger: true,
    });
    if (!accepted) {
      return;
    }
    setIsSaving(true);
    setErrorMessage('');
    try {
      await returnInvoice(invoice.id);
      onChanged();
    } catch (error) {
      setErrorMessage(describeAdminError(error));
    } finally {
      setIsSaving(false);
    }
  };
  return (
    <div className="driver-assignment">
      <p className="invoice-status-note">يمكن إرجاع الفاتورة إذا لم تُحصَّل. التحصيل عند التسليم يمنع الإرجاع.</p>
      <button type="button" className="ds-btn ds-danger" disabled={isSaving} onClick={() => void submit()}>
        إرجاع للمستودع
      </button>
      {errorMessage && <p className="form-error invoice-action-error">{errorMessage}</p>}
    </div>
  );
}

function idleNote(status: InvoiceRecord['status']): string {
  if (status === 'ASSIGNED' || status === 'OUT_FOR_DELIVERY') {
    return 'الفاتورة عند السائق. نتيجة التسليم يسجّلها من تطبيقه، لا من هنا.';
  }
  if (status === 'DELIVERED_PAID') {
    return 'سُلّمت الفاتورة وحُصّلت. لا يوجد قرار إداري على هذه الحالة.';
  }
  return 'لا يوجد إجراء توزيع لهذه الحالة.';
}
