/// A failure the driver app can show without exposing a stack trace.
sealed class Failure {
  const Failure(this.message);

  final String message;
}

/// The request did not reach a usable driver response.
final class ServerFailure extends Failure {
  const ServerFailure(super.message);
}

/// The driver can correct this before the request is sent.
final class ValidationFailure extends Failure {
  const ValidationFailure(super.message);
}

/// The server rejected the token or the credentials.
final class UnauthenticatedFailure extends Failure {
  const UnauthenticatedFailure(super.message);
}
