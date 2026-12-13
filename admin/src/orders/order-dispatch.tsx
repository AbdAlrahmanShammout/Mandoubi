import { useState, type FormEvent, type ReactElement } from 'react';
import { assignDelivery, searchDrivers } from '@/api/admin-api-client';
import { describeAdminError } from '@/api/admin-api-error';
import type { OrderRecord } from '@/api/api-types';
import { PartyField, toDriverChoice, type PartyChoice } from '@/accounts/party-field';
import { useConfirm } from '@/components/confirm-dialog';

interface OrderDispatchProps {
  readonly order: OrderRecord;
  readonly onChanged: () => void;
}

/**
 * Assigns one driver to the whole order once every invoice is approved or rejected.
 */
export function OrderDispatch({ order, onChanged }: OrderDispatchProps): ReactElement {
  const confirm = useConfirm();
  const [driver, setDriver] = useState<PartyChoice | null>(null);
  const [errorMessage, setErrorMessage] = useState('');
  const [isSaving, setIsSaving] = useState(false);
  const sendAgain = order.status === 'INCOMPLETE';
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
        title: sendAgain ? 'إعادة إسناد الطلب؟' : 'إسناد الطلب لهذا السائق؟',
        body: sendAgain
          ? `تخرج الفواتير التي لم تُسلَّم أو عادت للمستودع مع ${driver.name}. الفواتير المسلّمة والمرفوضة تبقى كما هي.`
          : `تُسنَد فواتير الطلب الموافق عليها إلى ${driver.name}. الفواتير المرفوضة لا تخرج معه.`,
        confirmLabel: sendAgain ? 'إعادة الإسناد' : 'إسناد الطلب',
      });
      if (!accepted) {
        return;
      }
      await assignDelivery(order.id, driver.id);
      onChanged();
    } catch (error) {
      setErrorMessage(describeAdminError(error));
    } finally {
      setIsSaving(false);
    }
  };
  return (
    <form className="driver-assignment party-assignment order-dispatch" onSubmit={(event) => void submit(event)}>
      <PartyField
        kind={`assign-order-${order.id}`}
        label={sendAgain ? 'سائق إعادة التوصيل' : 'سائق الطلب'}
        placeholder="الاسم أو رقم الموبايل"
        selected={driver}
        onSelect={setDriver}
        load={loadActiveDrivers}
      />
      <button type="submit" className="ds-btn ds-primary" disabled={isSaving}>
        {sendAgain ? 'إعادة الإسناد' : 'إسناد الطلب'}
      </button>
      {errorMessage && <p className="form-error invoice-action-error">{errorMessage}</p>}
    </form>
  );
}

async function loadActiveDrivers(search: string): Promise<readonly PartyChoice[]> {
  const page = await searchDrivers({ search, status: 'ACTIVE', limit: 8, offset: 0 });
  return page.items.map((driver) => toDriverChoice(driver));
}
