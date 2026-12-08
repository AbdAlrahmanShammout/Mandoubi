import { useState, type ReactElement } from 'react';

interface ProductImageProps {
  readonly src: string | null;
}

/**
 * Product photo, or the platform mark washed with white when none is stored.
 */
export function ProductImage({ src }: ProductImageProps): ReactElement {
  const [failedSrc, setFailedSrc] = useState<string | null>(null);
  const hasPhoto = src !== null && src.length > 0 && failedSrc !== src;
  if (hasPhoto) {
    return <img src={src} alt="" onError={() => setFailedSrc(src)} />;
  }
  return (
    <span className="product-image-placeholder">
      <img src="/brand/mandoubi-logo.svg" alt="" />
    </span>
  );
}
