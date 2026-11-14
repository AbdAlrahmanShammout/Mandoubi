import 'package:json_annotation/json_annotation.dart';
import 'package:delivery/domain/entities/delivery/delivery_result.dart';
import 'package:delivery/domain/entities/delivery/non_delivery_reason.dart';
import 'package:delivery/domain/entities/delivery/recorded_delivery.dart';

part 'recorded_delivery_dto.g.dart';

/// `DeliveryEventResponse` fields the driver confirms after one submit.
@JsonSerializable()
class RecordedDeliveryDto {
  const RecordedDeliveryDto({
    required this.id,
    required this.assignmentId,
    required this.invoiceId,
    required this.driverId,
    required this.result,
    required this.occurredAt,
    required this.invoiceStatus,
    this.nonDeliveryReason,
    this.note,
    this.recipientName,
  });

  final int id;
  final int assignmentId;
  final int invoiceId;
  final int driverId;
  final String result;
  final String? nonDeliveryReason;
  final String? note;
  final String? recipientName;
  final String occurredAt;
  final String invoiceStatus;

  factory RecordedDeliveryDto.fromJson(Map<String, dynamic> json) {
    return _$RecordedDeliveryDtoFromJson(json);
  }

  Map<String, dynamic> toJson() => _$RecordedDeliveryDtoToJson(this);

  RecordedDelivery toEntity() {
    final DeliveryResult? parsed = DeliveryResult.fromApi(result);
    if (parsed == null) {
      throw FormatException('Unknown result $result');
    }
    return RecordedDelivery(
      id: id,
      assignmentId: assignmentId,
      invoiceId: invoiceId,
      driverId: driverId,
      result: parsed,
      reason: _reason(nonDeliveryReason),
      note: note,
      recipientName: recipientName,
      occurredAt: DateTime.parse(occurredAt),
      invoiceStatus: invoiceStatus,
    );
  }

  NonDeliveryReason? _reason(String? value) {
    if (value == null) {
      return null;
    }
    final NonDeliveryReason? parsed = NonDeliveryReason.fromApi(value);
    if (parsed == null) {
      throw FormatException('Unknown reason $value');
    }
    return parsed;
  }
}
