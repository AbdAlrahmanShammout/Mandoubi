/// Requests that change the pharmacy session.
sealed class AuthEvent {
  const AuthEvent();
}

/// Restores a stored session when the app opens.
final class SessionChecked extends AuthEvent {
  const SessionChecked();
}

/// Submits the sign-in form.
final class SignInSubmitted extends AuthEvent {
  const SignInSubmitted({required this.mobileNumber, required this.password});

  final String mobileNumber;
  final String password;
}

/// Asks the server to revoke the current session.
final class SignOutRequested extends AuthEvent {
  const SignOutRequested();
}

/// The server rejected the stored token on a later request.
final class SessionRevoked extends AuthEvent {
  const SessionRevoked();
}
