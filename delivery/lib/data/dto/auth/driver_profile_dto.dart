import 'package:json_annotation/json_annotation.dart';
import 'package:delivery/domain/entities/auth/driver_profile.dart';

part 'driver_profile_dto.g.dart';

/// `GET /driver/auth/me` payload. It is a user account, not the admin driver name.
@JsonSerializable()
class DriverProfileDto {
  const DriverProfileDto({
    required this.id,
    required this.role,
    required this.mobileNumber,
    required this.status,
  });

  final int id;
  final String role;
  final String mobileNumber;
  final String status;

  factory DriverProfileDto.fromJson(Map<String, dynamic> json) {
    return _$DriverProfileDtoFromJson(json);
  }

  Map<String, dynamic> toJson() => _$DriverProfileDtoToJson(this);

  DriverProfile toEntity() {
    return DriverProfile(
      id: id,
      role: role,
      mobileNumber: mobileNumber,
      status: status,
    );
  }
}
