import { Injectable } from '@nestjs/common';
import { BaseConfigService } from '@/config/base-config.service';

/**
 * Typed access to Amazon S3 storage settings.
 */
@Injectable()
export class S3ConfigService extends BaseConfigService {
  /**
   * AWS region that hosts the product-image bucket.
   */
  get region(): string {
    return this.getValue<string>('s3.region');
  }
  /**
   * Access key used by the server to write objects.
   */
  get accessKeyId(): string {
    return this.getValue<string>('s3.accessKeyId');
  }
  /**
   * Secret paired with the access key. It stays on the server.
   */
  get secretAccessKey(): string {
    return this.getValue<string>('s3.secretAccessKey');
  }
  /**
   * Bucket that stores product images.
   */
  get bucket(): string {
    return this.getValue<string>('s3.bucket');
  }
  /**
   * Public origin used to build display URLs. Trailing slashes are removed.
   */
  get publicBaseUrl(): string {
    return this.getValue<string>('s3.publicBaseUrl').replace(/\/$/, '');
  }
  /**
   * Builds the display URL for one stored object key.
   */
  buildPublicUrl(key: string): string {
    return `${this.publicBaseUrl}/${key}`;
  }
}
