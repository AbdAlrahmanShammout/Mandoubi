import 'package:dio/dio.dart';
import 'package:delivery/data/dto/auth/driver_profile_dto.dart';
import 'package:delivery/data/dto/auth/refresh_token_request_dto.dart';
import 'package:delivery/data/dto/auth/sign_in_request_dto.dart';
import 'package:delivery/data/dto/auth/sign_in_response_dto.dart';
import 'package:retrofit/retrofit.dart';

part 'auth_api_client.g.dart';

/// Driver audience auth routes. This client does not call pharmacy or admin routes.
@RestApi()
abstract class AuthApiClient {
  factory AuthApiClient(Dio dio, {String baseUrl}) = _AuthApiClient;

  @POST('/driver/auth/sign-in')
  Future<SignInResponseDto> signIn(@Body() SignInRequestDto request);

  @GET('/driver/auth/me')
  Future<DriverProfileDto> readMe();

  @POST('/driver/auth/sign-out')
  Future<void> signOut(@Body() RefreshTokenRequestDto request);
}
