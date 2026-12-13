import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import 'package:pharmacy/domain/entities/location/area.dart';
import 'package:pharmacy/domain/failure/failure.dart';
import 'package:pharmacy/domain/repositories/registration_repository.dart';

/// Loads the areas of the governorate the pharmacy selected.
@lazySingleton
class LoadAreasUseCase {
  LoadAreasUseCase(this._repository);

  final RegistrationRepository _repository;

  /// Asks the pharmacy API for one governorate's areas.
  Future<Either<Failure, List<Area>>> call(int governorateId) {
    return _repository.listAreas(governorateId);
  }
}
