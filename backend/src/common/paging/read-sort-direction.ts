/**
 * Keeps a requested direction only when it is one of the two supported values.
 */
export function readSortDirection(value: string | undefined, fallback: 'asc' | 'desc'): 'asc' | 'desc' {
  return value === 'asc' || value === 'desc' ? value : fallback;
}
