import 'package:injectable/injectable.dart';
import 'package:delivery/data/datasource/remote/auth_api_client.dart';
import 'package:delivery/data/dto/auth/driver_profile_dto.dart';
import 'package:delivery/data/dto/auth/refresh_token_request_dto.dart';
import 'package:delivery/data/dto/auth/sign_in_request_dto.dart';
import 'package:delivery/data/dto/auth/sign_in_response_dto.dart';

/// Remote calls for driver authentication.
@lazySingleton
class AuthRemoteDataSource {
  AuthRemoteDataSource(this._apiClient);

  final AuthApiClient _apiClient;

  Future<SignInResponseDto> signIn(SignInRequestDto request) {
    return _apiClient.signIn(request);
  }

  Future<DriverProfileDto> readMe() {
    return _apiClient.readMe();
  }

  Future<void> signOut(RefreshTokenRequestDto request) {
    return _apiClient.signOut(request);
  }
}
