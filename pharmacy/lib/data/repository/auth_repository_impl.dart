import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:pharmacy/core/storage/token_storage.dart';
import 'package:pharmacy/data/datasource/remote/auth_remote_data_source.dart';
import 'package:pharmacy/data/dto/auth/pharmacy_profile_dto.dart';
import 'package:pharmacy/data/dto/auth/sign_in_request_dto.dart';
import 'package:pharmacy/data/network/dio_failure_mapper.dart';
import 'package:pharmacy/domain/entities/auth/pharmacy_profile.dart';
import 'package:pharmacy/domain/failure/failure.dart';
import 'package:pharmacy/domain/repositories/auth_repository.dart';

/// Pharmacy auth repository. Presentation never calls the remote source directly.
@LazySingleton(as: AuthRepository)
class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._remoteDataSource, this._tokenStorage);

  final AuthRemoteDataSource _remoteDataSource;
  final TokenStorage _tokenStorage;

  @override
  bool hasSession() {
    final String? token = _tokenStorage.readToken();
    return token != null && token.isNotEmpty;
  }

  @override
  Future<Either<Failure, PharmacyProfile>> signIn({
    required String mobileNumber,
    required String password,
  }) async {
    try {
      final response = await _remoteDataSource.signIn(
        SignInRequestDto(mobileNumber: mobileNumber, password: password),
      );
      await _tokenStorage.saveToken(response.accessToken);
      await _tokenStorage.clearSessionEnded();
      final PharmacyProfileDto profile = await _remoteDataSource.readMe();
      return Right(profile.toEntity());
    } on DioException catch (error) {
      await _tokenStorage.clearToken();
      final bool credentials = error.requestOptions.path.endsWith(
        '/auth/sign-in',
      );
      return Left(mapDioFailure(error, credentials: credentials));
    }
  }

  @override
  Future<Either<Failure, PharmacyProfile>> readCurrentPharmacy() async {
    if (!hasSession()) {
      if (_tokenStorage.readSessionEnded()) {
        return const Left(
          UnauthenticatedFailure('انتهت الجلسة. سجّل الدخول من جديد'),
        );
      }
      return const Left(UnauthenticatedFailure(''));
    }
    try {
      final profile = await _remoteDataSource.readMe();
      return Right(profile.toEntity());
    } on DioException catch (error) {
      if (error.response?.statusCode == 401) {
        await _tokenStorage.clearToken();
      }
      return Left(mapDioFailure(error));
    }
  }

  @override
  Future<Either<Failure, void>> signOut() async {
    try {
      await _remoteDataSource.signOut();
      await _tokenStorage.clearToken();
      await _tokenStorage.clearSessionEnded();
      return const Right(null);
    } on DioException catch (error) {
      if (error.response?.statusCode == 401) {
        await _tokenStorage.clearToken();
        await _tokenStorage.clearSessionEnded();
        return const Right(null);
      }
      return Left(mapDioFailure(error));
    }
  }
}
