import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy/domain/entities/auth/pharmacy_profile.dart';
import 'package:pharmacy/domain/failure/failure.dart';
import 'package:pharmacy/domain/repositories/auth_repository.dart';
import 'package:pharmacy/domain/usecase/auth/sign_in_use_case.dart';

void main() {
  test('rejects a short password before calling the repository', () async {
    final _RecordingAuthRepository repository = _RecordingAuthRepository();
    final result = await SignInUseCase(
      repository,
    ).call(mobileNumber: '0999123456', password: 'short');
    expect(result.isLeft(), isTrue);
    expect(repository.signInCount, 0);
  });

  test('rejects an incomplete mobile number', () async {
    final _RecordingAuthRepository repository = _RecordingAuthRepository();
    final result = await SignInUseCase(
      repository,
    ).call(mobileNumber: '123', password: '12345678');
    expect(
      result.fold((failure) => failure.message, (_) => ''),
      'رقم الموبايل غير مكتمل',
    );
    expect(repository.signInCount, 0);
  });
}

class _RecordingAuthRepository implements AuthRepository {
  int signInCount = 0;

  @override
  bool hasSession() => false;

  @override
  Future<Either<Failure, PharmacyProfile>> readCurrentPharmacy() async {
    return const Left(UnauthenticatedFailure(''));
  }

  @override
  Future<Either<Failure, PharmacyProfile>> signIn({
    required String mobileNumber,
    required String password,
  }) async {
    signInCount += 1;
    return const Left(
      UnauthenticatedFailure('رقم الموبايل أو كلمة المرور غير صحيحة'),
    );
  }

  @override
  Future<Either<Failure, void>> signOut() async => const Right(null);
}
