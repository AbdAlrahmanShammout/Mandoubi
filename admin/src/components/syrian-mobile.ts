const SYRIAN_MOBILE_PREFIX = '09';
const SYRIAN_MOBILE_LOCAL_LENGTH = 8;

/**
 * Keeps at most eight digits after the fixed 09 prefix.
 */
export function keepLocalDigits(value: string): string {
  return value.replace(/\D/g, '').slice(0, SYRIAN_MOBILE_LOCAL_LENGTH);
}

/**
 * Builds the stored mobile number from the eight digits the person typed.
 */
export function toSyrianMobile(localDigits: string): string {
  return `${SYRIAN_MOBILE_PREFIX}${localDigits}`;
}

/**
 * True when the person has typed all eight digits.
 */
export function isCompleteLocalMobile(localDigits: string): boolean {
  return localDigits.length === SYRIAN_MOBILE_LOCAL_LENGTH;
}

/**
 * Drops the stored 09 prefix so the field shows the eight local digits.
 */
export function fromSyrianMobile(mobileNumber: string): string {
  if (mobileNumber.startsWith(SYRIAN_MOBILE_PREFIX)) {
    return keepLocalDigits(mobileNumber.slice(SYRIAN_MOBILE_PREFIX.length));
  }
  return keepLocalDigits(mobileNumber);
}
