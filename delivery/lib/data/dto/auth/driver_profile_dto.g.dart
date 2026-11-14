// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'driver_profile_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

DriverProfileDto _$DriverProfileDtoFromJson(Map<String, dynamic> json) =>
    DriverProfileDto(
      id: (json['id'] as num).toInt(),
      role: json['role'] as String,
      mobileNumber: json['mobileNumber'] as String,
      status: json['status'] as String,
    );

Map<String, dynamic> _$DriverProfileDtoToJson(DriverProfileDto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'role': instance.role,
      'mobileNumber': instance.mobileNumber,
      'status': instance.status,
    };
