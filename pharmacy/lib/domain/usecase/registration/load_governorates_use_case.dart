import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import 'package:pharmacy/domain/entities/location/governorate.dart';
import 'package:pharmacy/domain/failure/failure.dart';
import 'package:pharmacy/domain/repositories/registration_repository.dart';

/// Loads the governorates shown on the registration form.
@lazySingleton
class LoadGovernoratesUseCase {
  LoadGovernoratesUseCase(this._repository);

  final RegistrationRepository _repository;

  /// Asks the pharmacy API for every governorate.
  Future<Either<Failure, List<Governorate>>> call() {
    return _repository.listGovernorates();
  }
}
