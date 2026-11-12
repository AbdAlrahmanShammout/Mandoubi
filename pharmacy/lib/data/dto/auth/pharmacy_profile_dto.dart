import 'package:json_annotation/json_annotation.dart';
import 'package:pharmacy/domain/entities/auth/pharmacy_profile.dart';

part 'pharmacy_profile_dto.g.dart';

/// `GET /pharmacy/auth/me` payload.
@JsonSerializable()
class PharmacyProfileDto {
  const PharmacyProfileDto({
    required this.id,
    required this.name,
    required this.mobileNumber,
    required this.address,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final String name;
  final String mobileNumber;
  final String address;
  final String status;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory PharmacyProfileDto.fromJson(Map<String, dynamic> json) {
    return _$PharmacyProfileDtoFromJson(json);
  }

  Map<String, dynamic> toJson() => _$PharmacyProfileDtoToJson(this);

  PharmacyProfile toEntity() {
    return PharmacyProfile(
      id: id,
      name: name,
      mobileNumber: mobileNumber,
      address: address,
      status: status,
    );
  }
}
