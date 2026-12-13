import type { ReactElement } from 'react';
import { keepLocalDigits } from '@/components/syrian-mobile';

interface MobileNumberFieldProps {
  readonly value: string;
  readonly onChange: (localDigits: string) => void;
  readonly autoComplete?: string;
}

/**
 * Mobile field that keeps 09 fixed and accepts the remaining eight digits.
 */
export function MobileNumberField({ value, onChange, autoComplete = 'tel' }: MobileNumberFieldProps): ReactElement {
  return (
    <div className="mobile-prefix-field" dir="ltr">
      <b>09</b>
      <input
        value={value}
        inputMode="numeric"
        autoComplete={autoComplete}
        maxLength={8}
        placeholder="12345678"
        onChange={(event) => onChange(keepLocalDigits(event.target.value))}
      />
    </div>
  );
}
