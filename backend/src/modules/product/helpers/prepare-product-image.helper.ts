import { ValidationExceptions } from '@/common/exceptions/validation.exception';
import { PRODUCT_IMAGE_EXTENSIONS, PRODUCT_IMAGE_MAX_BYTES, ProductImageMimeType } from '@/modules/product/constants/product-image.constant';
import { PreparedProductImage, ProductImageFile } from '@/modules/product/defs/product-image.defs';

const JPEG_SIGNATURE = Buffer.from([0xff, 0xd8, 0xff]);
const PNG_SIGNATURE = Buffer.from([0x89, 0x50, 0x4e, 0x47]);
const WEBP_RIFF = Buffer.from('RIFF');
const WEBP_MARK = Buffer.from('WEBP');

/**
 * Rejects a missing, oversized, or unsupported product image and returns the stored type.
 */
export function prepareProductImage(file: ProductImageFile | undefined): PreparedProductImage {
  if (!file || file.buffer.length === 0) {
    throw invalidProductImage('Choose a JPEG, PNG, or WebP image.');
  }
  if (file.size > PRODUCT_IMAGE_MAX_BYTES || file.buffer.length > PRODUCT_IMAGE_MAX_BYTES) {
    throw invalidProductImage('The image must be 5 MB or smaller.');
  }
  const mimeType = readProductImageMimeType(file.buffer);
  if (!mimeType) {
    throw invalidProductImage('The image must be a JPEG, PNG, or WebP file.');
  }
  return {
    buffer: file.buffer,
    mimeType,
    extension: PRODUCT_IMAGE_EXTENSIONS[mimeType],
  };
}

/**
 * Builds the object key for one product image.
 */
export function buildProductImageKey(productId: number, objectId: string, extension: string): string {
  return `products/${productId}/${objectId}.${extension}`;
}

/**
 * Reads the S3 object key from a stored display URL. Foreign URLs are ignored.
 */
export function readStoredImageKey(imageUrl: string | null, publicBaseUrl: string): string | null {
  if (!imageUrl) {
    return null;
  }
  const prefix = `${publicBaseUrl.replace(/\/$/, '')}/`;
  if (!imageUrl.startsWith(prefix)) {
    return null;
  }
  const key = imageUrl.slice(prefix.length);
  return key.startsWith('products/') ? key : null;
}

function readProductImageMimeType(buffer: Buffer): ProductImageMimeType | null {
  if (buffer.subarray(0, JPEG_SIGNATURE.length).equals(JPEG_SIGNATURE)) {
    return 'image/jpeg';
  }
  if (buffer.subarray(0, PNG_SIGNATURE.length).equals(PNG_SIGNATURE)) {
    return 'image/png';
  }
  if (buffer.length >= 12 && buffer.subarray(0, 4).equals(WEBP_RIFF) && buffer.subarray(8, 12).equals(WEBP_MARK)) {
    return 'image/webp';
  }
  return null;
}

function invalidProductImage(message: string): ValidationExceptions {
  return new ValidationExceptions({
    message: 'Invalid input',
    validationErrorObjects: [{ field: 'image', messages: [message] }],
  });
}
