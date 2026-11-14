// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'recorded_delivery_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

RecordedDeliveryDto _$RecordedDeliveryDtoFromJson(Map<String, dynamic> json) =>
    RecordedDeliveryDto(
      id: (json['id'] as num).toInt(),
      assignmentId: (json['assignmentId'] as num).toInt(),
      invoiceId: (json['invoiceId'] as num).toInt(),
      driverId: (json['driverId'] as num).toInt(),
      result: json['result'] as String,
      occurredAt: json['occurredAt'] as String,
      invoiceStatus: json['invoiceStatus'] as String,
      nonDeliveryReason: json['nonDeliveryReason'] as String?,
      note: json['note'] as String?,
      recipientName: json['recipientName'] as String?,
    );

Map<String, dynamic> _$RecordedDeliveryDtoToJson(
  RecordedDeliveryDto instance,
) => <String, dynamic>{
  'id': instance.id,
  'assignmentId': instance.assignmentId,
  'invoiceId': instance.invoiceId,
  'driverId': instance.driverId,
  'result': instance.result,
  'nonDeliveryReason': instance.nonDeliveryReason,
  'note': instance.note,
  'recipientName': instance.recipientName,
  'occurredAt': instance.occurredAt,
  'invoiceStatus': instance.invoiceStatus,
};
