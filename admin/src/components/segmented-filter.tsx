import type { ReactElement } from 'react';

interface SegmentedFilterProps {
  readonly label: string;
  readonly value: string;
  readonly options: readonly (readonly [string, string])[];
  readonly onChange: (value: string) => void;
}

/**
 * Choice bar matching the pharmacy order filter: a soft track and a white selected chip.
 */
export function SegmentedFilter({ label, value, options, onChange }: SegmentedFilterProps): ReactElement {
  return (
    <div className="filter-group">
      <small>{label}</small>
      <div className="segmented-filter" role="group" aria-label={label}>
        {options.map(([optionValue, optionLabel]) => (
          <button key={optionValue} type="button" aria-pressed={value === optionValue} onClick={() => onChange(optionValue)}>
            {optionLabel}
          </button>
        ))}
      </div>
    </div>
  );
}
