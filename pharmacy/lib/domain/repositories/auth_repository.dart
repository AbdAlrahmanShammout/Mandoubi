import 'package:dartz/dartz.dart';
import 'package:pharmacy/domain/entities/auth/pharmacy_profile.dart';
import 'package:pharmacy/domain/failure/failure.dart';

/// Pharmacy sign-in, the current profile, and server sign-out.
abstract class AuthRepository {
  /// Exchanges the mobile number and password for a session, then reads the profile.
  Future<Either<Failure, PharmacyProfile>> signIn({
    required String mobileNumber,
    required String password,
  });

  /// Revokes the server session and drops the device token.
  Future<Either<Failure, void>> signOut();

  /// Reads the pharmacy named by the stored token.
  Future<Either<Failure, PharmacyProfile>> readCurrentPharmacy();

  /// Whether a token is stored on this device.
  bool hasSession();
}
