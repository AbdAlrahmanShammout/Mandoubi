import { AppException } from '@/common/exceptions/app.exception';
import { ErrorKind } from '@/common/exceptions/error-kind.enum';

/**
 * Amazon S3 rejected or failed a storage operation.
 */
export class S3StorageException extends AppException {
  constructor() {
    super({
      message: 'The product image could not be stored',
      code: 'IMAGE_STORAGE_FAILED',
      kind: ErrorKind.DEPENDENCY_FAILURE,
      userFriendly: true,
    });
  }
}
