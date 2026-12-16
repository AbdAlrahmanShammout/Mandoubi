import type { ReactElement } from 'react';
import { Icon } from '@/components/icon';

interface NamedCount {
  readonly id: number;
  readonly name: string;
  readonly pharmacyCount: number;
}

/**
 * Sorts a small in-memory list by its name or its pharmacy count.
 */
export function sortNamedCounts<T extends NamedCount>(rows: readonly T[], sort: ColumnSort | null): readonly T[] {
  if (!sort) {
    return rows;
  }
  const factor = sort.sortDirection === 'desc' ? -1 : 1;
  return [...rows].sort((left, right) => {
    const compared = sort.sortBy === 'pharmacyCount' ? left.pharmacyCount - right.pharmacyCount : left.name.localeCompare(right.name, 'ar');
    return factor * compared || left.id - right.id;
  });
}

export interface ColumnSort {
  readonly sortBy: string;
  readonly sortDirection: 'asc' | 'desc';
}

/**
 * Column title that requests the next server or client sort for that column.
 */
export function SortHeader({ label, column, sort, onSort, align = 'start', firstDirection = 'asc' }: {
  readonly label: string;
  readonly column: string;
  readonly sort: ColumnSort | null;
  readonly onSort: (sort: ColumnSort) => void;
  readonly align?: 'start' | 'center';
  readonly firstDirection?: 'asc' | 'desc';
}): ReactElement {
  const isActive = sort?.sortBy === column;
  const direction = isActive ? sort.sortDirection : firstDirection;
  const nextDirection = isActive && sort.sortDirection === 'asc' ? 'desc' : isActive ? 'asc' : firstDirection;
  const className = ['sort-header', isActive ? 'is-active' : '', isActive && direction === 'asc' ? 'is-asc' : ''].filter(Boolean).join(' ');
  return (
    <th className={align === 'center' ? 'cell-center' : undefined} aria-sort={isActive ? (direction === 'asc' ? 'ascending' : 'descending') : 'none'}>
      <button type="button" className={className} onClick={() => onSort({ sortBy: column, sortDirection: nextDirection })}>
        <span>{label}</span>
        <span className="sort-mark" aria-hidden="true">
          <Icon name="chevron" size={12} />
        </span>
      </button>
    </th>
  );
}
