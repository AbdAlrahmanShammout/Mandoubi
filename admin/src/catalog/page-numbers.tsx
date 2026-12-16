import type { ReactElement } from 'react';

const PAGE_WINDOW = 8;

interface PageNumbersProps {
  readonly page: number;
  readonly pageCount: number;
  readonly onPageChange: (page: number) => void;
}

type PageToken = number | 'gap';

/**
 * Page buttons for an admin list: a window of pages, then an ellipsis, then the last page.
 */
export function PageNumbers({ page, pageCount, onPageChange }: PageNumbersProps): ReactElement {
  const lastPage = Math.max(pageCount, 1);
  const currentPage = Math.min(Math.max(page, 1), lastPage);
  const tokens = buildPageTokens(currentPage, lastPage);
  return (
    <div className="page-numbers" role="navigation" aria-label="الصفحات">
      <button type="button" disabled={currentPage <= 1} onClick={() => onPageChange(currentPage - 1)}>
        السابق
      </button>
      {tokens.map((token, index) => renderToken(token, index, currentPage, onPageChange))}
      <button type="button" disabled={currentPage >= lastPage} onClick={() => onPageChange(currentPage + 1)}>
        التالي
      </button>
    </div>
  );
}

function renderToken(token: PageToken, index: number, currentPage: number, onPageChange: (page: number) => void): ReactElement {
  if (token === 'gap') {
    return <span key={`gap-${index}`} className="page-gap" aria-hidden>…</span>;
  }
  if (token === currentPage) {
    return <b key={token} aria-current="page">{token}</b>;
  }
  return (
    <button key={token} type="button" aria-label={`الصفحة ${token}`} onClick={() => onPageChange(token)}>
      {token}
    </button>
  );
}

function buildPageTokens(page: number, pageCount: number): PageToken[] {
  if (pageCount <= PAGE_WINDOW + 1) {
    return range(1, pageCount);
  }
  let start = page - 3;
  let end = start + PAGE_WINDOW - 1;
  if (start < 1) {
    start = 1;
    end = PAGE_WINDOW;
  }
  if (end > pageCount) {
    end = pageCount;
    start = pageCount - PAGE_WINDOW + 1;
  }
  if (start <= 3) {
    start = 1;
  }
  if (end >= pageCount - 2) {
    end = pageCount;
  }
  const tokens: PageToken[] = [];
  if (start > 1) {
    tokens.push(1, 'gap');
  }
  for (let number = start; number <= end; number += 1) {
    tokens.push(number);
  }
  if (end < pageCount) {
    tokens.push('gap', pageCount);
  }
  return tokens;
}

function range(start: number, end: number): number[] {
  const numbers: number[] = [];
  for (let number = start; number <= end; number += 1) {
    numbers.push(number);
  }
  return numbers;
}
