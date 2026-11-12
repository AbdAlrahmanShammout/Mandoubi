import 'package:json_annotation/json_annotation.dart';

part 'sign_in_request_dto.g.dart';

/// Body sent to `POST /pharmacy/auth/sign-in`.
@JsonSerializable()
class SignInRequestDto {
  const SignInRequestDto({required this.mobileNumber, required this.password});

  final String mobileNumber;
  final String password;

  factory SignInRequestDto.fromJson(Map<String, dynamic> json) {
    return _$SignInRequestDtoFromJson(json);
  }

  Map<String, dynamic> toJson() => _$SignInRequestDtoToJson(this);
}
