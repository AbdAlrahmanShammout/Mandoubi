import { useDeferredValue, useState, type ReactElement } from 'react';
import { describeAdminError } from '@/api/admin-api-error';
import type { DriverRecord, PharmacyAccountStatus, PharmacyRecord } from '@/api/api-types';
import { PageBanner, useLoad } from '@/catalog/page-state';
import { Badge } from '@/components/badge';

const STATUS_LABEL: Record<PharmacyAccountStatus, string> = {
  ACTIVE: 'فعّال',
  DISABLED: 'متوقف',
  PENDING: 'بانتظار الموافقة',
  REJECTED: 'مرفوض',
};

const STATUS_TONE: Record<PharmacyAccountStatus, string> = {
  ACTIVE: 'green',
  DISABLED: 'neutral',
  PENDING: 'amber',
  REJECTED: 'red',
};

export interface PartyChoice {
  readonly id: number;
  readonly name: string;
  readonly mobileNumber: string;
  readonly detail: string;
  readonly status: PharmacyAccountStatus;
}

/**
 * Maps a pharmacy account into the shared search row.
 */
export function toPharmacyChoice(pharmacy: PharmacyRecord): PartyChoice {
  return {
    id: pharmacy.id,
    name: pharmacy.name,
    mobileNumber: pharmacy.mobileNumber,
    detail: pharmacy.address,
    status: pharmacy.status,
  };
}

/**
 * Maps a driver account into the shared search row.
 */
export function toDriverChoice(driver: DriverRecord): PartyChoice {
  return {
    id: driver.id,
    name: driver.name,
    mobileNumber: driver.mobileNumber,
    detail: '',
    status: driver.status,
  };
}

interface PartyFieldProps {
  readonly kind: string;
  readonly label: string;
  readonly placeholder: string;
  readonly selected: PartyChoice | null;
  readonly onSelect: (party: PartyChoice | null) => void;
  readonly load: (search: string) => Promise<readonly PartyChoice[]>;
}

/**
 * Search box for one pharmacy or driver. The chosen row replaces the typed id.
 */
export function PartyField({ kind, label, placeholder, selected, onSelect, load }: PartyFieldProps): ReactElement {
  const [query, setQuery] = useState('');
  const [isOpen, setIsOpen] = useState(false);
  const search = useDeferredValue(query).trim();
  const { data, errorMessage, isLoading } = useLoad(
    `${kind}-${isOpen ? search : 'closed'}`,
    () => (isOpen ? load(search) : Promise.resolve([])),
    describeAdminError,
  );
  const choose = (party: PartyChoice): void => {
    setQuery('');
    setIsOpen(false);
    onSelect(party);
  };
  return (
    <div className="party-field field">
      {label}
      {selected ? (
        <div className="party-selected">
          <PartySummary party={selected} />
          <button type="button" className="ds-btn ds-secondary" onClick={() => onSelect(null)}>
            تغيير
          </button>
        </div>
      ) : (
        <input
          value={query}
          placeholder={placeholder}
          onFocus={() => setIsOpen(true)}
          onChange={(event) => {
            setQuery(event.target.value);
            setIsOpen(true);
          }}
        />
      )}
      {isOpen && !selected && (
        <PartyResults parties={data ?? []} isLoading={isLoading} errorMessage={errorMessage} hasQuery={search.length > 0} onChoose={choose} />
      )}
    </div>
  );
}

function PartyResults({ parties, isLoading, errorMessage, hasQuery, onChoose }: { readonly parties: readonly PartyChoice[]; readonly isLoading: boolean; readonly errorMessage: string; readonly hasQuery: boolean; readonly onChoose: (party: PartyChoice) => void }): ReactElement {
  return (
    <div className="party-results">
      <PageBanner message={errorMessage} />
      {isLoading && parties.length === 0 && <p className="invoice-status-note">جارٍ البحث</p>}
      {!isLoading && !errorMessage && parties.length === 0 && <p className="invoice-status-note">{hasQuery ? 'لا توجد نتائج لهذا البحث.' : 'لا توجد حسابات.'}</p>}
      {parties.map((party) => (
        <button key={party.id} type="button" onMouseDown={(event) => event.preventDefault()} onClick={() => onChoose(party)}>
          <PartySummary party={party} />
        </button>
      ))}
    </div>
  );
}

function PartySummary({ party }: { readonly party: PartyChoice }): ReactElement {
  return (
    <span>
      <b>
        {party.name} <Badge tone={STATUS_TONE[party.status]}>{STATUS_LABEL[party.status]}</Badge>
      </b>
      <small>
        {party.mobileNumber}
        {party.detail.length > 0 ? ` · ${party.detail}` : ''}
      </small>
    </span>
  );
}
