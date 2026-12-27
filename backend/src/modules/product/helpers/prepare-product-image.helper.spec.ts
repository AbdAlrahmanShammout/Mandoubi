import { describe, expect, it } from '@jest/globals';
import { ValidationExceptions } from '@/common/exceptions/validation.exception';
import { PRODUCT_IMAGE_MAX_BYTES } from '@/modules/product/constants/product-image.constant';
import { buildProductImageKey, prepareProductImage, readStoredImageKey } from '@/modules/product/helpers/prepare-product-image.helper';

const JPEG_BYTES = Buffer.from([0xff, 0xd8, 0xff, 0xe0, 0x00, 0x10]);
const PNG_BYTES = Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]);
const WEBP_BYTES = Buffer.concat([Buffer.from('RIFF'), Buffer.from([0x10, 0x00, 0x00, 0x00]), Buffer.from('WEBP')]);

describe('prepare product image', () => {
  it('accepts JPEG, PNG, and WebP signatures', () => {
    expect(prepareProductImage({ buffer: JPEG_BYTES, size: JPEG_BYTES.length }).mimeType).toBe('image/jpeg');
    expect(prepareProductImage({ buffer: PNG_BYTES, size: PNG_BYTES.length }).extension).toBe('png');
    expect(prepareProductImage({ buffer: WEBP_BYTES, size: WEBP_BYTES.length }).extension).toBe('webp');
  });
  it('rejects a missing file, an oversized file, and an unsupported type', () => {
    expect(() => prepareProductImage(undefined)).toThrow(ValidationExceptions);
    expect(() => prepareProductImage({ buffer: JPEG_BYTES, size: PRODUCT_IMAGE_MAX_BYTES + 1 })).toThrow(ValidationExceptions);
    expect(() => prepareProductImage({ buffer: Buffer.from('not-an-image'), size: 12 })).toThrow(ValidationExceptions);
  });
  it('builds a product key and reads it back from the public URL', () => {
    const key = buildProductImageKey(12, 'abc123', 'webp');
    expect(key).toBe('products/12/abc123.webp');
    expect(readStoredImageKey(`https://cdn.example.com/${key}`, 'https://cdn.example.com')).toBe(key);
    expect(readStoredImageKey('https://other.example.com/photo.png', 'https://cdn.example.com')).toBeNull();
  });
});
