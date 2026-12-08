import { useDeferredValue, useState, type ReactElement } from 'react';
import { Link } from 'react-router-dom';
import { describeAdminError } from '@/api/admin-api-error';
import type { PartyChoice } from '@/accounts/party-field';
import { ServerSearch } from '@/catalog/list-controls';
import { PageBanner, useLoad } from '@/catalog/page-state';
import { Badge } from '@/components/badge';

const DIRECTORY_PAGE_SIZE = 8;

interface AccountPage {
  readonly items: readonly PartyChoice[];
  readonly total: number;
}

interface AccountDirectoryProps {
  readonly kind: string;
  readonly title: string;
  readonly hint: string;
  readonly placeholder: string;
  readonly emptyLabel: string;
  readonly actionLabel: string;
  readonly to: (id: number) => string;
  readonly load: (input: { readonly search: string; readonly limit: number; readonly offset: number }) => Promise<AccountPage>;
}

/**
 * Searchable pharmacy or driver list that opens the account without typing an id.
 */
export function AccountDirectory({ kind, title, hint, placeholder, emptyLabel, actionLabel, to, load }: AccountDirectoryProps): ReactElement {
  const [query, setQuery] = useState('');
  const [page, setPage] = useState(1);
  const search = useDeferredValue(query).trim();
  const offset = (page - 1) * DIRECTORY_PAGE_SIZE;
  const { data, errorMessage, isLoading, reload } = useLoad(
    `${kind}-${search}-${offset}`,
    () => load({ search, limit: DIRECTORY_PAGE_SIZE, offset }),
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
      <PageBanner message={errorMessage} onRetry={reload} />
      <div className="account-results">
        {parties.map((party) => (
          <Link key={party.id} to={to(party.id)} className="account-result">
            <span>
              <b>{party.name}</b>
              <small>
                {party.mobileNumber}
                {party.detail.length > 0 ? ` · ${party.detail}` : ''}
              </small>
            </span>
            <Badge tone={party.status === 'ACTIVE' ? 'green' : 'red'}>{party.status === 'ACTIVE' ? 'فعّال' : 'متوقف'}</Badge>
            <em>{actionLabel}</em>
          </Link>
        ))}
        {isLoading && parties.length === 0 && <p className="invoice-status-note">جارٍ البحث</p>}
        {!isLoading && !errorMessage && total === 0 && <p className="invoice-status-note">{search.length > 0 ? 'لا توجد نتائج لهذا البحث.' : emptyLabel}</p>}
      </div>
      <DirectoryPager page={page} total={total} onPageChange={setPage} />
    </section>
  );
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
