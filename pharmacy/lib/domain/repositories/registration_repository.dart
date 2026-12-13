import 'package:dartz/dartz.dart';
import 'package:pharmacy/domain/entities/location/area.dart';
import 'package:pharmacy/domain/entities/location/governorate.dart';
import 'package:pharmacy/domain/entities/registration/pharmacy_registration.dart';
import 'package:pharmacy/domain/failure/failure.dart';

/// Public lists and the pharmacy application. No session is required.
abstract class RegistrationRepository {
  /// Lists governorates.
  Future<Either<Failure, List<Governorate>>> listGovernorates();

  /// Lists the areas of one governorate.
  Future<Either<Failure, List<Area>>> listAreas(int governorateId);

  /// Sends a pending pharmacy application.
  Future<Either<Failure, void>> register(PharmacyRegistration input);
}
