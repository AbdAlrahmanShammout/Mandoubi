import 'package:pharmacy/domain/entities/auth/pharmacy_profile.dart';

/// Session state for the pharmacy app.
sealed class AuthState {
  const AuthState();
}

/// The stored token is being checked.
final class AuthChecking extends AuthState {
  const AuthChecking();
}

/// Sign-in or sign-out is in progress.
final class AuthSubmitting extends AuthState {
  const AuthSubmitting({this.pharmacy});

  /// Present while an open session is signing out, so the shell stays visible.
  final PharmacyProfile? pharmacy;
}

/// A pharmacy session is open.
final class Authenticated extends AuthState {
  const Authenticated(this.pharmacy);

  final PharmacyProfile pharmacy;
}

/// No usable session is stored.
final class Unauthenticated extends AuthState {
  const Unauthenticated({this.message, this.sessionEnded = false});

  final String? message;
  final bool sessionEnded;
}
