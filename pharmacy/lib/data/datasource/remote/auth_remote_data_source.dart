import 'package:injectable/injectable.dart';
import 'package:pharmacy/data/datasource/remote/auth_api_client.dart';
import 'package:pharmacy/data/dto/auth/pharmacy_profile_dto.dart';
import 'package:pharmacy/data/dto/auth/sign_in_request_dto.dart';
import 'package:pharmacy/data/dto/auth/sign_in_response_dto.dart';

/// Remote calls for pharmacy authentication.
@lazySingleton
class AuthRemoteDataSource {
  AuthRemoteDataSource(this._apiClient);

  final AuthApiClient _apiClient;

  Future<SignInResponseDto> signIn(SignInRequestDto request) {
    return _apiClient.signIn(request);
  }

  Future<PharmacyProfileDto> readMe() {
    return _apiClient.readMe();
  }

  Future<void> signOut() {
    return _apiClient.signOut();
  }
}
