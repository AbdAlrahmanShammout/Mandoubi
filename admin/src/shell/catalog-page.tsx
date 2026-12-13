import type { ReactElement, ReactNode } from 'react';
import { Link } from 'react-router-dom';
import { Icon } from '@/components/icon';

interface CatalogPageProps {
  readonly crumb: string;
  readonly title: string;
  readonly description: string;
  readonly actionLabel?: string;
  readonly actionTo?: string;
  readonly actionKind?: 'create' | 'back';
  readonly children: ReactNode;
}

/**
 * Catalog page inside the shell, using the locked list and form header.
 */
export function CatalogPage({ crumb, title, description, actionLabel, actionTo, actionKind = 'create', children }: CatalogPageProps): ReactElement {
  return (
    <>
      <header className="catalog-header">
        <div className="catalog-heading">
          <div className="catalog-trail">
            {actionKind === 'back' && actionTo && <PageAction label="الرجوع" to={actionTo} kind="back" />}
            <small>{crumb}</small>
          </div>
          <h4>{title}</h4>
          <p>{description}</p>
        </div>
        {actionKind === 'create' && actionLabel && actionTo && <PageAction label={actionLabel} to={actionTo} kind="create" />}
      </header>
      {children}
    </>
  );
}

function PageAction({ label, to, kind }: { readonly label: string; readonly to: string; readonly kind: 'create' | 'back' }): ReactElement {
  if (kind === 'back') {
    return (
      <Link className="catalog-back" to={to}>
        <Icon name="arrow" size={16} />
        {label}
      </Link>
    );
  }
  return (
    <Link className="ds-btn ds-primary" to={to}>
      <span>＋</span> {label}
    </Link>
  );
}
