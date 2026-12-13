import 'package:dartz/dartz.dart';
import 'package:delivery/domain/entities/auth/driver_profile.dart';
import 'package:delivery/domain/failure/failure.dart';

/// Driver sign-in, the current account, and leaving this device.
abstract class AuthRepository {
  /// Exchanges the mobile number and password for a token, then reads the account.
  Future<Either<Failure, DriverProfile>> signIn({
    required String mobileNumber,
    required String password,
  });

  /// Revokes this device's refresh token and drops the stored tokens.
  Future<Either<Failure, void>> signOut();

  /// Reads the driver named by the stored token.
  Future<Either<Failure, DriverProfile>> readCurrentDriver();

  /// Whether a token is stored on this device.
  bool hasSession();
}
