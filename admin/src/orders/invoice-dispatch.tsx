import { useState, type ReactElement } from 'react';
import { returnInvoice } from '@/api/admin-api-client';
import { describeAdminError } from '@/api/admin-api-error';
import type { InvoiceRecord, OrderStatus } from '@/api/api-types';
import { useConfirm } from '@/components/confirm-dialog';

interface InvoiceDispatchProps {
  readonly invoice: InvoiceRecord;
  readonly orderStatus: OrderStatus;
  readonly onChanged: () => void;
}

/**
 * Returns one invoice to the warehouse. Driver assignment belongs to the order.
 */
export function InvoiceDispatch({ invoice, orderStatus, onChanged }: InvoiceDispatchProps): ReactElement {
  if (invoice.status === 'NOT_DELIVERED' || invoice.status === 'DELIVERED_UNPAID') {
    return <ReturnAction invoice={invoice} onChanged={onChanged} />;
  }
  return <p className="invoice-status-note">{idleNote(invoice.status, orderStatus)}</p>;
}

function ReturnAction({ invoice, onChanged }: Pick<InvoiceDispatchProps, 'invoice' | 'onChanged'>): ReactElement {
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

function idleNote(status: InvoiceRecord['status'], orderStatus: OrderStatus): string {
  if (status === 'APPROVED' && orderStatus === 'READY') {
    return 'إسناد السائق يتم على الطلب كاملاً، بعد انتهاء مراجعة كل الفواتير.';
  }
  if (status === 'APPROVED' && orderStatus === 'ASSIGNED') {
    return 'الفاتورة عند السائق مع بقية فواتير الطلب الموافق عليها. نتيجة التسليم تُسجَّل من تطبيقه.';
  }
  if (status === 'ASSIGNED' || status === 'OUT_FOR_DELIVERY') {
    return 'الفاتورة عند السائق. نتيجة التسليم يسجّلها من تطبيقه، لا من هنا.';
  }
  if (status === 'DELIVERED_PAID') {
    return 'سُلّمت الفاتورة وحُصّلت. لا يوجد قرار إداري على هذه الحالة.';
  }
  if (status === 'RETURNED_TO_WAREHOUSE') {
    return 'عادت الفاتورة للمستودع. إعادة إخراجها تتم بإسناد الطلب من أعلى الصفحة.';
  }
  return 'لا يوجد إجراء توزيع لهذه الحالة.';
}
