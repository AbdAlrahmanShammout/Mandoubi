import { Module } from '@nestjs/common';
import { S3ObjectStorageService } from '@/providers/s3/s3-object-storage.service';

/**
 * Amazon S3 object storage. Imported by the modules that store files.
 */
@Module({
  providers: [S3ObjectStorageService],
  exports: [S3ObjectStorageService],
})
export class S3ProviderModule {}
