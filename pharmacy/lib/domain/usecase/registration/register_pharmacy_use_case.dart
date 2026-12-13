import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import 'package:pharmacy/domain/entities/registration/pharmacy_registration.dart';
import 'package:pharmacy/domain/failure/failure.dart';
import 'package:pharmacy/domain/repositories/registration_repository.dart';

/// Checks a pharmacy application, then sends it as pending.
@lazySingleton
class RegisterPharmacyUseCase {
  RegisterPharmacyUseCase(this._repository);

  final RegistrationRepository _repository;
  static final RegExp _mobilePattern = RegExp(r'^09[0-9]{8}$');

  /// Returns a validation failure or the server result.
  Future<Either<Failure, void>> call(PharmacyRegistration input) {
    if (input.name.trim().length < 2 ||
        input.licenseHolderName.trim().length < 2) {
      return Future.value(
        const Left(ValidationFailure('أكمل اسم الصيدلية واسم صاحب الترخيص')),
      );
    }
    if (input.governorateId < 1 || input.areaId < 1) {
      return Future.value(
        const Left(ValidationFailure('اختر المحافظة والمنطقة')),
      );
    }
    if (input.addressDetail.trim().length < 2) {
      return Future.value(
        const Left(ValidationFailure('اكتب العنوان بالتفصيل')),
      );
    }
    if (!_mobilePattern.hasMatch(input.mobileNumber)) {
      return Future.value(
        const Left(ValidationFailure('رقم الموبايل غير مكتمل')),
      );
    }
    if (input.password.length < 8) {
      return Future.value(
        const Left(ValidationFailure('كلمة المرور يجب أن تكون 8 أحرف على الأقل')),
      );
    }
    return _repository.register(input);
  }
}
