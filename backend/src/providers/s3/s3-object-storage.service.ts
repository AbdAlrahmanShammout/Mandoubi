import { DeleteObjectCommand, PutObjectCommand, S3Client } from '@aws-sdk/client-s3';
import { Injectable } from '@nestjs/common';
import { S3ConfigService } from '@/config/s3/s3-config.service';
import { UploadS3ObjectInput } from '@/providers/s3/defs/s3-object.defs';
import { S3StorageException } from '@/providers/s3/exceptions/s3-storage.exception';

const OBJECT_CACHE_CONTROL = 'public, max-age=31536000, immutable';

/**
 * Writes and deletes objects in the configured Amazon S3 bucket.
 */
@Injectable()
export class S3ObjectStorageService {
  private readonly client: S3Client;
  constructor(private readonly s3Config: S3ConfigService) {
    this.client = new S3Client({
      region: this.s3Config.region,
      credentials: {
        accessKeyId: this.s3Config.accessKeyId,
        secretAccessKey: this.s3Config.secretAccessKey,
      },
    });
  }
  /**
   * Stores one object and returns its public display URL.
   */
  async uploadObject(input: UploadS3ObjectInput): Promise<string> {
    try {
      await this.client.send(new PutObjectCommand({
        Bucket: this.s3Config.bucket,
        Key: input.key,
        Body: input.body,
        ContentType: input.contentType,
        CacheControl: OBJECT_CACHE_CONTROL,
      }));
    } catch {
      throw new S3StorageException();
    }
    return this.s3Config.buildPublicUrl(input.key);
  }
  /**
   * Removes one object. A missing object is treated as already deleted.
   */
  async deleteObject(key: string): Promise<void> {
    try {
      await this.client.send(new DeleteObjectCommand({
        Bucket: this.s3Config.bucket,
        Key: key,
      }));
    } catch {
      throw new S3StorageException();
    }
  }
}
