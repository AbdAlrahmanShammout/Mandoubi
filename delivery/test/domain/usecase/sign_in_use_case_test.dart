import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:delivery/domain/entities/auth/driver_profile.dart';
import 'package:delivery/domain/failure/failure.dart';
import 'package:delivery/domain/repositories/auth_repository.dart';
import 'package:delivery/domain/usecase/auth/sign_in_use_case.dart';

void main() {
  test('rejects a short password before calling the repository', () async {
    final _RecordingAuthRepository repository = _RecordingAuthRepository();
    final result = await SignInUseCase(
      repository,
    ).call(mobileNumber: '0999123456', password: 'short');
    expect(result.isLeft(), isTrue);
    expect(repository.signInCount, 0);
  });

  test('rejects a password longer than the server allows', () async {
    final _RecordingAuthRepository repository = _RecordingAuthRepository();
    final result = await SignInUseCase(
      repository,
    ).call(mobileNumber: '0999123456', password: 'x' * 129);
    expect(
      result.fold((Failure failure) => failure.message, (_) => ''),
      'كلمة المرور طويلة',
    );
    expect(repository.signInCount, 0);
  });

  test('rejects an incomplete mobile number', () async {
    final _RecordingAuthRepository repository = _RecordingAuthRepository();
    final result = await SignInUseCase(
      repository,
    ).call(mobileNumber: '123', password: '12345678');
    expect(
      result.fold((Failure failure) => failure.message, (_) => ''),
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
  Future<Either<Failure, DriverProfile>> readCurrentDriver() async {
    return const Left(UnauthenticatedFailure(''));
  }

  @override
  Future<Either<Failure, DriverProfile>> signIn({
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
