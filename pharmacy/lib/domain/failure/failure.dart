/// A failure the pharmacy app can show without exposing a stack trace.
sealed class Failure {
  const Failure(this.message);

  final String message;
}

/// The request did not reach a usable pharmacy response.
final class ServerFailure extends Failure {
  const ServerFailure(super.message);
}

/// The pharmacist can correct this before the request is sent.
final class ValidationFailure extends Failure {
  const ValidationFailure(super.message);
}

/// The server rejected the session or the credentials.
final class UnauthenticatedFailure extends Failure {
  const UnauthenticatedFailure(super.message);
}
