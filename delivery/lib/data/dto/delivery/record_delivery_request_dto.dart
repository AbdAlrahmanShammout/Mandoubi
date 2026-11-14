import 'package:json_annotation/json_annotation.dart';

part 'record_delivery_request_dto.g.dart';

/// Body for `POST /driver/deliveries/:invoiceId/result`. Null fields are omitted.
@JsonSerializable(includeIfNull: false)
class RecordDeliveryRequestDto {
  const RecordDeliveryRequestDto({
    required this.result,
    this.recipientName,
    this.nonDeliveryReason,
    this.note,
  });

  final String result;
  final String? recipientName;
  final String? nonDeliveryReason;
  final String? note;

  factory RecordDeliveryRequestDto.fromJson(Map<String, dynamic> json) {
    return _$RecordDeliveryRequestDtoFromJson(json);
  }

  Map<String, dynamic> toJson() => _$RecordDeliveryRequestDtoToJson(this);
}
