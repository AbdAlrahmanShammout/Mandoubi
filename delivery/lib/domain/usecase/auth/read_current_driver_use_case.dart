import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import 'package:delivery/domain/entities/auth/driver_profile.dart';
import 'package:delivery/domain/failure/failure.dart';
import 'package:delivery/domain/repositories/auth_repository.dart';

/// Loads the driver for a token that is already on the device.
@lazySingleton
class ReadCurrentDriverUseCase {
  ReadCurrentDriverUseCase(this._repository);

  final AuthRepository _repository;

  Future<Either<Failure, DriverProfile>> call() {
    return _repository.readCurrentDriver();
  }
}
