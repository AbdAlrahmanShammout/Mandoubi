import 'package:json_annotation/json_annotation.dart';

part 'refresh_token_request_dto.g.dart';

/// Refresh token sent to revoke this driver device.
@JsonSerializable()
class RefreshTokenRequestDto {
  const RefreshTokenRequestDto({required this.refreshToken});

  final String refreshToken;

  factory RefreshTokenRequestDto.fromJson(Map<String, dynamic> json) {
    return _$RefreshTokenRequestDtoFromJson(json);
  }

  Map<String, dynamic> toJson() => _$RefreshTokenRequestDtoToJson(this);
}
