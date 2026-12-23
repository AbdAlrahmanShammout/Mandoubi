/**
 * Trims a barcode and stores a missing barcode as an empty string.
 */
export function normalizeProductBarcode(barcode?: string | null): string {
  return barcode?.trim() ?? '';
}
