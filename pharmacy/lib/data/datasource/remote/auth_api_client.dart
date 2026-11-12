import 'package:dio/dio.dart';
import 'package:pharmacy/data/dto/auth/pharmacy_profile_dto.dart';
import 'package:pharmacy/data/dto/auth/sign_in_request_dto.dart';
import 'package:pharmacy/data/dto/auth/sign_in_response_dto.dart';
import 'package:retrofit/retrofit.dart';

part 'auth_api_client.g.dart';

/// Pharmacy audience auth routes.
@RestApi()
abstract class AuthApiClient {
  factory AuthApiClient(Dio dio, {String baseUrl}) = _AuthApiClient;

  @POST('/pharmacy/auth/sign-in')
  Future<SignInResponseDto> signIn(@Body() SignInRequestDto request);

  @GET('/pharmacy/auth/me')
  Future<PharmacyProfileDto> readMe();

  @POST('/pharmacy/auth/sign-out')
  Future<void> signOut();
}
