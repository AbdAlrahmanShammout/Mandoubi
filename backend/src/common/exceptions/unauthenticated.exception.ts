import { AppException } from './app.exception';
import { ErrorKind } from './error-kind.enum';

/**
 * The request has no usable credentials.
 */
export class UnauthenticatedException extends AppException {
  constructor(message = 'Authentication is required', code = 'UNAUTHENTICATED') {
    super({
      message,
      code,
      kind: ErrorKind.UNAUTHENTICATED,
      userFriendly: true,
    });
  }
}
