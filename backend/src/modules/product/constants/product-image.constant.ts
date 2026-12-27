/**
 * Largest product image accepted by the admin upload.
 */
export const PRODUCT_IMAGE_MAX_BYTES = 5 * 1024 * 1024;

/**
 * Accepted image types and the file extension stored in Amazon S3.
 */
export const PRODUCT_IMAGE_EXTENSIONS = {
  'image/jpeg': 'jpg',
  'image/png': 'png',
  'image/webp': 'webp',
} as const;

export type ProductImageMimeType = keyof typeof PRODUCT_IMAGE_EXTENSIONS;
