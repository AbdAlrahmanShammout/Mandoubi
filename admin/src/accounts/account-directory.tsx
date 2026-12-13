import { useDeferredValue, useState, type ReactElement } from 'react';
import { Link } from 'react-router-dom';
import { describeAdminError } from '@/api/admin-api-error';
import type { PharmacyAccountStatus } from '@/api/api-types';
import { ServerSearch } from '@/catalog/list-controls';
import { PageBanner, useLoad } from '@/catalog/page-state';
import { Badge } from '@/components/badge';
import { Icon } from '@/components/icon';
import { SegmentedFilter } from '@/components/segmented-filter';

const DIRECTORY_PAGE_SIZE = 8;

interface AccountFigureLine {
  readonly label: string;
  readonly text: string;
}

interface AccountBreakdown {
  readonly label: string;
  readonly count: number;
}

export interface AccountRow {
  readonly id: number;
  readonly name: string;
  readonly mobileNumber: string;
  readonly detail: string;
  readonly status: PharmacyAccountStatus;
  readonly countLabel: string;
  readonly breakdown: readonly AccountBreakdown[];
  readonly lines: readonly AccountFigureLine[];
}

interface AccountPage {
  readonly items: readonly AccountRow[];
  readonly total: number;
}

interface DirectoryFilter {
  readonly value: string;
  readonly label: string;
  readonly emptyLabel: string;
}

interface AccountLoadInput {
  readonly search: string;
  readonly limit: number;
  readonly offset: number;
  readonly ledger: string;
}

interface AccountDirectoryProps {
  readonly kind: string;
  readonly title: string;
  readonly hint: string;
  readonly placeholder: string;
  readonly emptyLabel: string;
  readonly filters: readonly DirectoryFilter[];
  readonly actionLabel: string;
  readonly to: (id: number) => string;
  readonly load: (input: AccountLoadInput) => Promise<AccountPage>;
}

/**
 * Searchable pharmacy or driver list that opens the account without typing an id.
 */
export function AccountDirectory({ kind, title, hint, placeholder, emptyLabel, filters, actionLabel, to, load }: AccountDirectoryProps): ReactElement {
  const [query, setQuery] = useState('');
  const [ledger, setLedger] = useState('');
  const [page, setPage] = useState(1);
  const search = useDeferredValue(query).trim();
  const offset = (page - 1) * DIRECTORY_PAGE_SIZE;
  const selectedFilter = filters.find((filter) => filter.value === ledger);
  const { data, errorMessage, isLoading, reload } = useLoad(
    `${kind}-${search}-${ledger}-${offset}`,
    () => load({ search, limit: DIRECTORY_PAGE_SIZE, offset, ledger }),
    describeAdminError,
  );
  const parties = data?.items ?? [];
  const total = data?.total ?? 0;
  return (
    <section className="catalog-form-section account-directory">
      <h5>{title}</h5>
      <p className="image-note">{hint}</p>
      <ServerSearch
        label="بحث"
        placeholder={placeholder}
        value={query}
        onChange={(value) => {
          setQuery(value);
          setPage(1);
        }}
      />
      <SegmentedFilter
        label="عرض"
        value={ledger.length > 0 ? ledger : 'ALL'}
        options={[['ALL', 'الكل'], ...filters.map((filter) => [filter.value, filter.label] as const)]}
        onChange={(value) => {
          setLedger(value === 'ALL' ? '' : value);
          setPage(1);
        }}
      />
      <PageBanner message={errorMessage} onRetry={reload} />
      <div className="account-results">
        {parties.map((party) => (
          <Link key={party.id} to={to(party.id)} className="account-result">
            <span>
              <b>{party.name}</b>
              <small className="account-meta">
                {party.detail.length > 0 && (
                  <span className="account-address">
                    <Icon name="pin" size={13} />
                    <span>{party.detail}</span>
                  </span>
                )}
                <span className="account-phone">
                  <Icon name="phone" size={13} />
                  <bdi>{party.mobileNumber}</bdi>
                </span>
              </small>
            </span>
            <Badge tone={party.status === 'ACTIVE' ? 'green' : 'red'}>{party.status === 'ACTIVE' ? 'فعّال' : 'متوقف'}</Badge>
            <em>{actionLabel}</em>
            <AccountFigures countLabel={party.countLabel} breakdown={party.breakdown} lines={party.lines} />
          </Link>
        ))}
        {isLoading && parties.length === 0 && <p className="invoice-status-note">جارٍ البحث</p>}
        {!isLoading && !errorMessage && total === 0 && <p className="invoice-status-note">{resolveEmptyLabel(search, emptyLabel, selectedFilter)}</p>}
      </div>
      <DirectoryPager page={page} total={total} onPageChange={setPage} />
    </section>
  );
}

function AccountFigures({ countLabel, breakdown, lines }: { readonly countLabel: string; readonly breakdown: readonly AccountBreakdown[]; readonly lines: readonly AccountFigureLine[] }): ReactElement {
  return (
    <span className="account-figures">
      <span className="account-figure account-count">
        <Icon name="box" size={14} />
        {countLabel}
        {breakdown.length > 0 && (
          <span className="account-count-tip">
            {breakdown.map((row) => (
              <span key={row.label}>
                {row.label} <b>{row.count}</b>
              </span>
            ))}
          </span>
        )}
      </span>
      {lines.map((line) => (
        <span key={line.label} className="account-figure">
          <Icon name="card" size={14} />
          {line.label}: {line.text}
        </span>
      ))}
    </span>
  );
}

function resolveEmptyLabel(search: string, emptyLabel: string, filter: DirectoryFilter | undefined): string {
  if (search.length > 0) {
    return 'لا توجد نتائج لهذا البحث.';
  }
  return filter?.emptyLabel ?? emptyLabel;
}

function DirectoryPager({ page, total, onPageChange }: { readonly page: number; readonly total: number; readonly onPageChange: (page: number) => void }): ReactElement | null {
  if (total <= DIRECTORY_PAGE_SIZE) {
    return null;
  }
  const pageCount = Math.ceil(total / DIRECTORY_PAGE_SIZE);
  const start = (page - 1) * DIRECTORY_PAGE_SIZE + 1;
  const end = Math.min(total, page * DIRECTORY_PAGE_SIZE);
  return (
    <div className="account-pager">
      <span>
        عرض {start}–{end} من {total}
      </span>
      <div>
        <button type="button" className="ds-btn ds-secondary" disabled={page <= 1} onClick={() => onPageChange(page - 1)}>
          السابق
        </button>
        <button type="button" className="ds-btn ds-secondary" disabled={page >= pageCount} onClick={() => onPageChange(page + 1)}>
          التالي
        </button>
      </div>
    </div>
  );
}
