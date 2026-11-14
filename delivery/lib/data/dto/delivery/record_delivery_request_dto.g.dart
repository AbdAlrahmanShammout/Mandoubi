// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'record_delivery_request_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

RecordDeliveryRequestDto _$RecordDeliveryRequestDtoFromJson(
  Map<String, dynamic> json,
) => RecordDeliveryRequestDto(
  result: json['result'] as String,
  recipientName: json['recipientName'] as String?,
  nonDeliveryReason: json['nonDeliveryReason'] as String?,
  note: json['note'] as String?,
);

Map<String, dynamic> _$RecordDeliveryRequestDtoToJson(
  RecordDeliveryRequestDto instance,
) => <String, dynamic>{
  'result': instance.result,
  'recipientName': ?instance.recipientName,
  'nonDeliveryReason': ?instance.nonDeliveryReason,
  'note': ?instance.note,
};
