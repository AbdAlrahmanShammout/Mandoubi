// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pharmacy_profile_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PharmacyProfileDto _$PharmacyProfileDtoFromJson(Map<String, dynamic> json) =>
    PharmacyProfileDto(
      id: (json['id'] as num).toInt(),
      name: json['name'] as String,
      mobileNumber: json['mobileNumber'] as String,
      address: json['address'] as String,
      status: json['status'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );

Map<String, dynamic> _$PharmacyProfileDtoToJson(PharmacyProfileDto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'mobileNumber': instance.mobileNumber,
      'address': instance.address,
      'status': instance.status,
      'createdAt': instance.createdAt.toIso8601String(),
      'updatedAt': instance.updatedAt.toIso8601String(),
    };
