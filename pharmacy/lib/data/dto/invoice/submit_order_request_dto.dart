import 'package:json_annotation/json_annotation.dart';

part 'submit_order_request_dto.g.dart';

/// One paid line sent to `POST /pharmacy/orders`.
@JsonSerializable()
class SubmitOrderItemDto {
  const SubmitOrderItemDto({
    required this.productId,
    required this.paidQuantity,
  });

  final int productId;
  final int paidQuantity;

  factory SubmitOrderItemDto.fromJson(Map<String, dynamic> json) {
    return _$SubmitOrderItemDtoFromJson(json);
  }

  Map<String, dynamic> toJson() => _$SubmitOrderItemDtoToJson(this);
}

/// Body of `POST /pharmacy/orders`. Free units are calculated by the server.
@JsonSerializable(explicitToJson: true)
class SubmitOrderRequestDto {
  const SubmitOrderRequestDto({required this.items});

  final List<SubmitOrderItemDto> items;

  factory SubmitOrderRequestDto.fromJson(Map<String, dynamic> json) {
    return _$SubmitOrderRequestDtoFromJson(json);
  }

  Map<String, dynamic> toJson() => _$SubmitOrderRequestDtoToJson(this);
}
