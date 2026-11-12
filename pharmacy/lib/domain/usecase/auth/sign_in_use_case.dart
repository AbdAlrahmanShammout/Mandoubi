import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import 'package:pharmacy/domain/entities/auth/pharmacy_profile.dart';
import 'package:pharmacy/domain/failure/failure.dart';
import 'package:pharmacy/domain/repositories/auth_repository.dart';

/// Checks the sign-in fields, then asks the pharmacy API for a session.
@lazySingleton
class SignInUseCase {
  SignInUseCase(this._repository);

  final AuthRepository _repository;
  static final RegExp _mobilePattern = RegExp(r'^\+?[0-9]{8,15}$');
  static const int _minimumPasswordLength = 8;

  Future<Either<Failure, PharmacyProfile>> call({
    required String mobileNumber,
    required String password,
  }) {
    final String mobile = mobileNumber.trim();
    final String secret = password;
    if (mobile.isEmpty || secret.isEmpty) {
      return Future.value(
        const Left(ValidationFailure('أدخل رقم الموبايل وكلمة المرور')),
      );
    }
    if (!_mobilePattern.hasMatch(mobile)) {
      return Future.value(
        const Left(ValidationFailure('رقم الموبايل غير مكتمل')),
      );
    }
    if (secret.length < _minimumPasswordLength) {
      return Future.value(
        const Left(
          ValidationFailure('كلمة المرور يجب أن تكون 8 أحرف على الأقل'),
        ),
      );
    }
    return _repository.signIn(mobileNumber: mobile, password: secret);
  }
}
