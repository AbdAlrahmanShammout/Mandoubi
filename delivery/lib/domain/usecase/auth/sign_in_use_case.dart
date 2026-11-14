import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import 'package:delivery/domain/entities/auth/driver_profile.dart';
import 'package:delivery/domain/failure/failure.dart';
import 'package:delivery/domain/repositories/auth_repository.dart';

/// Checks the sign-in fields, then asks the driver API for a token.
@lazySingleton
class SignInUseCase {
  SignInUseCase(this._repository);

  final AuthRepository _repository;
  static final RegExp _mobilePattern = RegExp(r'^\+?[0-9]{8,15}$');
  static const int _minimumPasswordLength = 8;
  static const int _maximumPasswordLength = 128;

  Future<Either<Failure, DriverProfile>> call({
    required String mobileNumber,
    required String password,
  }) {
    final String mobile = mobileNumber.trim();
    if (mobile.isEmpty || password.isEmpty) {
      return Future.value(
        const Left(ValidationFailure('أدخل رقم الموبايل وكلمة المرور')),
      );
    }
    if (!_mobilePattern.hasMatch(mobile)) {
      return Future.value(
        const Left(ValidationFailure('رقم الموبايل غير مكتمل')),
      );
    }
    if (password.length < _minimumPasswordLength) {
      return Future.value(
        const Left(
          ValidationFailure('كلمة المرور يجب أن تكون 8 أحرف على الأقل'),
        ),
      );
    }
    if (password.length > _maximumPasswordLength) {
      return Future.value(const Left(ValidationFailure('كلمة المرور طويلة')));
    }
    return _repository.signIn(mobileNumber: mobile, password: password);
  }
}
