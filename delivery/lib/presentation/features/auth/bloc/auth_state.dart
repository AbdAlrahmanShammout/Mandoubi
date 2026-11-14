import 'package:delivery/domain/entities/auth/driver_profile.dart';

/// Session state for the driver app.
sealed class AuthState {
  const AuthState();
}

/// The stored token is being checked.
final class AuthChecking extends AuthState {
  const AuthChecking();
}

/// Sign-in or sign-out is in progress.
final class AuthSubmitting extends AuthState {
  const AuthSubmitting({this.driver});

  /// Present while an open session is leaving, so the shell stays visible.
  final DriverProfile? driver;
}

/// A driver token is on this device and the account was read.
final class Authenticated extends AuthState {
  const Authenticated(this.driver);

  final DriverProfile driver;
}

/// No usable token is stored.
final class Unauthenticated extends AuthState {
  const Unauthenticated({this.message, this.sessionEnded = false});

  final String? message;
  final bool sessionEnded;
}
