import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import 'package:pharmacy/domain/entities/auth/pharmacy_profile.dart';
import 'package:pharmacy/domain/failure/failure.dart';
import 'package:pharmacy/domain/repositories/auth_repository.dart';

/// Loads the pharmacy for a token that is already on the device.
@lazySingleton
class ReadCurrentPharmacyUseCase {
  ReadCurrentPharmacyUseCase(this._repository);

  final AuthRepository _repository;

  Future<Either<Failure, PharmacyProfile>> call() {
    return _repository.readCurrentPharmacy();
  }
}
