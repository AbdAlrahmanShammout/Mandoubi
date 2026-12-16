const GROUP_SIZE = 3;
const MONEY_PATTERN = /^(?:0|[1-9]\d{0,12})(?:\.\d{1,2})?$/;
const RATE_PATTERN = /^(?:0|[1-9]\d{0,12})(?:\.\d{1,4})?$/;

/**
 * Groups the whole part of a decimal every three digits.
 * Inputs sent to the API stay without separators.
 */
export function formatGroupedDecimal(value: string | number): string {
  const text = String(value).trim();
  const match = /^(-?)(\d+)(?:\.(\d+))?$/.exec(text);
  if (!match) {
    return text;
  }
  const sign = match[1] ?? '';
  const whole = match[2] ?? '';
  const fraction = match[3];
  const grouped = groupDigits(whole);
  return fraction === undefined ? `${sign}${grouped}` : `${sign}${grouped}.${fraction}`;
}

const OLD_SYP_FACTOR = 100n;

/**
 * Syrian-pound amount as a whole number, grouped every three digits.
 * A stored value such as 15000.00 is shown as 15,000.
 */
export function formatSypAmount(value: string | number): string {
  const text = String(value).replace(/,/g, '').trim();
  const match = /^(-?)(\d+)(?:\.(\d+))?$/.exec(text);
  if (!match) {
    return String(value).trim();
  }
  const sign = match[1] === '-' ? '-' : '';
  const whole = (match[2] ?? '0').replace(/^0+(?=\d)/, '') || '0';
  const rounded = roundWholePounds(whole, match[3] ?? '');
  return `${sign}${groupDigits(rounded)}`;
}

/**
 * Old Syrian-pound figure: the displayed whole pounds with two zeros added.
 * 251 is shown as 25,100.
 */
export function formatOldSypAmount(value: string | number): string {
  const displayed = formatSypAmount(value).replace(/,/g, '');
  if (!/^-?\d+$/.test(displayed)) {
    return formatSypAmount(value);
  }
  const isNegative = displayed.startsWith('-');
  const whole = isNegative ? displayed.slice(1) : displayed;
  const oldAmount = (BigInt(whole) * OLD_SYP_FACTOR).toString();
  return formatSypAmount(isNegative ? `-${oldAmount}` : oldAmount);
}

/**
 * Keeps a typed Syrian-pound price as grouped digits, dropping any fraction.
 */
export function formatSypInput(value: string): string {
  const whole = value.replace(/,/g, '').split('.')[0]?.replace(/\D/g, '').replace(/^0+(?=\d)/, '') ?? '';
  if (whole.length === 0) {
    return '';
  }
  return groupDigits(whole);
}

/**
 * Positive money amount accepted by the admin API, without grouping separators.
 */
export function normalizeMoney(value: string): string | null {
  const normalized = value.replace(/,/g, '').trim();
  if (!MONEY_PATTERN.test(normalized) || Number(normalized) <= 0) {
    return null;
  }
  return normalized;
}

/**
 * Positive exchange rate with at most four fraction digits.
 */
export function normalizeRate(value: string): string | null {
  const normalized = value.replace(/,/g, '').trim();
  if (!RATE_PATTERN.test(normalized) || Number(normalized) <= 0) {
    return null;
  }
  return normalized;
}

/**
 * Whole number that is at least the given minimum.
 */
export function readInteger(value: string, minimum: number): number | null {
  const normalized = value.trim();
  if (!/^\d+$/.test(normalized)) {
    return null;
  }
  const parsed = Number(normalized);
  if (!Number.isInteger(parsed) || parsed < minimum) {
    return null;
  }
  return parsed;
}

/**
 * Preview of a Syrian-pound price rounded to a whole pound.
 */
export function previewSypPrice(usdAmount: string, usdToSyp: string): string {
  const usd = Number(usdAmount.replace(/,/g, ''));
  const rate = Number(usdToSyp.replace(/,/g, ''));
  if (!Number.isFinite(usd) || !Number.isFinite(rate) || usd <= 0 || rate <= 0) {
    return '';
  }
  return formatSypAmount(Math.round(usd * rate).toString());
}

function groupDigits(digits: string): string {
  return digits.replace(new RegExp(`\\B(?=(\\d{${GROUP_SIZE}})+(?!\\d))`, 'g'), ',');
}

function roundWholePounds(whole: string, fraction: string): string {
  if (fraction.length === 0 || /^0+$/.test(fraction)) {
    return whole;
  }
  const cents = Number(fraction.padEnd(2, '0').slice(0, 2));
  if (cents < 50) {
    return whole;
  }
  return (BigInt(whole) + 1n).toString();
}

/**
 * Local datetime value for an input from an ISO timestamp.
 */
export function toDateTimeLocal(value: string | null): string {
  if (!value) {
    return '';
  }
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) {
    return '';
  }
  const pad = (part: number): string => String(part).padStart(2, '0');
  return `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())}T${pad(date.getHours())}:${pad(date.getMinutes())}`;
}

/**
 * ISO timestamp from a datetime-local input.
 */
export function fromDateTimeLocal(value: string): string | null {
  if (value.trim().length === 0) {
    return null;
  }
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) {
    return null;
  }
  return date.toISOString();
}

/**
 * Adds decimal money strings in cents so a receipt total stays exact.
 */
export function sumMoney(amounts: readonly string[]): string {
  const cents = amounts.reduce((total, amount) => total + readCents(amount), 0);
  const absolute = Math.abs(cents);
  const sign = cents < 0 ? '-' : '';
  return `${sign}${Math.floor(absolute / 100)}.${String(absolute % 100).padStart(2, '0')}`;
}

function readCents(amount: string): number {
  const [whole, fraction = ''] = amount.split('.');
  const negative = whole.startsWith('-');
  const digits = negative ? whole.slice(1) : whole;
  const cents = Number(digits || '0') * 100 + Number(`${fraction}00`.slice(0, 2));
  return negative ? -cents : cents;
}

/**
 * Arabic date and time for record timestamps.
 */
export function formatDateTime(value: string): string {
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) {
    return value;
  }
  return new Intl.DateTimeFormat('ar-SY', { dateStyle: 'medium', timeStyle: 'short' }).format(date);
}

/**
 * Arabic calendar date without a time.
 */
export function formatDate(value: Date): string {
  return new Intl.DateTimeFormat('ar-SY', { weekday: 'long', day: 'numeric', month: 'long', year: 'numeric' }).format(value);
}
