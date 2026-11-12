import 'package:json_annotation/json_annotation.dart';

part 'sign_in_response_dto.g.dart';

/// Access token returned by pharmacy sign-in.
@JsonSerializable()
class SignInResponseDto {
  const SignInResponseDto({
    required this.accessToken,
    required this.tokenType,
    required this.expiresIn,
  });

  final String accessToken;
  final String tokenType;
  final String expiresIn;

  factory SignInResponseDto.fromJson(Map<String, dynamic> json) {
    return _$SignInResponseDtoFromJson(json);
  }

  Map<String, dynamic> toJson() => _$SignInResponseDtoToJson(this);
}
