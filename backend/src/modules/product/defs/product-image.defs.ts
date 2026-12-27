/**
 * Uploaded product image before it is stored.
 */
export interface ProductImageFile {
  readonly buffer: Buffer;
  readonly size: number;
}

/**
 * Image bytes after type and size checks.
 */
export interface PreparedProductImage {
  readonly buffer: Buffer;
  readonly mimeType: string;
  readonly extension: string;
}
