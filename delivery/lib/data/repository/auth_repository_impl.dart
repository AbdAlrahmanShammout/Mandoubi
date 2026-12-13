import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:delivery/core/storage/token_storage.dart';
import 'package:delivery/data/datasource/remote/auth_remote_data_source.dart';
import 'package:delivery/data/dto/auth/driver_profile_dto.dart';
import 'package:delivery/data/dto/auth/refresh_token_request_dto.dart';
import 'package:delivery/data/dto/auth/sign_in_request_dto.dart';
import 'package:delivery/data/network/dio_failure_mapper.dart';
import 'package:delivery/domain/entities/auth/driver_profile.dart';
import 'package:delivery/domain/failure/failure.dart';
import 'package:delivery/domain/repositories/auth_repository.dart';

/// Driver auth repository. Presentation never calls the remote source directly.
@LazySingleton(as: AuthRepository)
class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._remoteDataSource, this._tokenStorage);

  final AuthRemoteDataSource _remoteDataSource;
  final TokenStorage _tokenStorage;

  @override
  bool hasSession() {
    final String? accessToken = _tokenStorage.readToken();
    final String? refreshToken = _tokenStorage.readRefreshToken();
    final bool hasAccessToken = accessToken != null && accessToken.isNotEmpty;
    final bool hasRefreshToken =
        refreshToken != null && refreshToken.isNotEmpty;
    return hasAccessToken || hasRefreshToken;
  }

  @override
  Future<Either<Failure, DriverProfile>> signIn({
    required String mobileNumber,
    required String password,
  }) async {
    try {
      final response = await _remoteDataSource.signIn(
        SignInRequestDto(mobileNumber: mobileNumber, password: password),
      );
      await _tokenStorage.saveSession(
        accessToken: response.accessToken,
        refreshToken: response.refreshToken,
      );
      final DriverProfileDto profile = await _remoteDataSource.readMe();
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
  Future<Either<Failure, DriverProfile>> readCurrentDriver() async {
    if (!hasSession()) {
      return const Left(UnauthenticatedFailure(''));
    }
    try {
      final DriverProfileDto profile = await _remoteDataSource.readMe();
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
    final String? refreshToken = _tokenStorage.readRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) {
      await _tokenStorage.clearToken();
      return const Right(null);
    }
    try {
      await _remoteDataSource.signOut(
        RefreshTokenRequestDto(refreshToken: refreshToken),
      );
      await _tokenStorage.clearToken();
      return const Right(null);
    } on DioException catch (error) {
      if (error.response?.statusCode == 401) {
        await _tokenStorage.clearToken();
        return const Right(null);
      }
      return Left(mapDioFailure(error));
    }
  }
}
