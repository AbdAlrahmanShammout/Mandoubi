/// Requests that change the driver session.
sealed class AuthEvent {
  const AuthEvent();
}

/// Restores a stored token when the app opens.
final class SessionChecked extends AuthEvent {
  const SessionChecked();
}

/// Submits the sign-in form.
final class SignInSubmitted extends AuthEvent {
  const SignInSubmitted({required this.mobileNumber, required this.password});

  final String mobileNumber;
  final String password;
}

/// Drops the token stored on this device.
final class SignOutRequested extends AuthEvent {
  const SignOutRequested();
}

/// A later request was rejected as unauthenticated.
final class SessionRevoked extends AuthEvent {
  const SessionRevoked();
}
