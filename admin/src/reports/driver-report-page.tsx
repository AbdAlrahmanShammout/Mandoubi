import type { ReactElement } from 'react';
import { Link } from 'react-router-dom';
import { getDriverReport } from '@/api/admin-api-client';
import { describeAdminError } from '@/api/admin-api-error';
import type { DriverReportHolding } from '@/api/api-types';
import { PageBanner, useLoad } from '@/catalog/page-state';
import { formatGroupedDecimal, formatSypAmount } from '@/format/format-value';
import { ReportSection } from '@/reports/report-section';
import { CatalogPage } from '@/shell/catalog-page';

/**
 * Delivery counts and the money each driver still holds.
 * Calls the admin reports controller. This report has no period.
 */
export function DriverReportPage(): ReactElement {
  const { data, errorMessage, isLoading, reload } = useLoad('driver-report', getDriverReport, describeAdminError);
  return (
    <CatalogPage crumb="التقارير / السائقون" title="السائقون" description="نفس أعداد التسليم والمبالغ المحفوظة في تسوية السائق، لكل سائق يعيده التقرير." actionTo="/reports" actionKind="back">
      <PageBanner message={errorMessage} onRetry={reload} />
      {isLoading && !data && (
        <div className="ds-empty">
          <b>جارٍ التحميل</b>
        </div>
      )}
      {data && (
        <ReportSection title="موقف السائقين" isEmpty={data.length === 0} emptyLabel="لا سائقين في التقرير.">
          <thead>
            <tr>
              <th>السائق</th>
              <th className="cell-center">مسندة</th>
              <th className="cell-center">سُلّمت ومدفوعة</th>
              <th className="cell-center">سُلّمت وغير مدفوعة</th>
              <th className="cell-center">لم تُسلّم</th>
              <th>المبالغ</th>
            </tr>
          </thead>
          <tbody>
            {data.map((row) => (
              <tr key={row.driverId}>
                <td>
                  <Link to={`/accounts/drivers/${row.driverId}`}>{row.driverName}</Link>
                </td>
                <td className="cell-center">{row.assignedCount}</td>
                <td className="cell-center">{row.deliveredPaidCount}</td>
                <td className="cell-center">{row.deliveredUnpaidCount}</td>
                <td className="cell-center">{row.notDeliveredCount}</td>
                <td>
                  <Holdings holdings={row.holdings} />
                </td>
              </tr>
            ))}
          </tbody>
        </ReportSection>
      )}
    </CatalogPage>
  );
}

function Holdings({ holdings }: { readonly holdings: readonly DriverReportHolding[] }): ReactElement {
  if (holdings.length === 0) {
    return <span>—</span>;
  }
  return (
    <div className="holding-cell">
      {holdings.map((holding) => (
        <div key={holding.currency} className="holding-line">
          <b>{holding.currency === 'USD' ? 'USD' : 'ل.س'}</b>
          <span>حُصّل {formatHoldingAmount(holding.collected, holding.currency)}</span>
          <span>سُلّم {formatHoldingAmount(holding.handedOver, holding.currency)}</span>
          <strong>متبقٍ {formatHoldingAmount(holding.held, holding.currency)}</strong>
        </div>
      ))}
    </div>
  );
}

function formatHoldingAmount(amount: string, currency: DriverReportHolding['currency']): string {
  return currency === 'SYP' ? formatSypAmount(amount) : formatGroupedDecimal(amount);
}
