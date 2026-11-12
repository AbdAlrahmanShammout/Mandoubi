// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'submit_order_request_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SubmitOrderItemDto _$SubmitOrderItemDtoFromJson(Map<String, dynamic> json) =>
    SubmitOrderItemDto(
      productId: (json['productId'] as num).toInt(),
      paidQuantity: (json['paidQuantity'] as num).toInt(),
    );

Map<String, dynamic> _$SubmitOrderItemDtoToJson(SubmitOrderItemDto instance) =>
    <String, dynamic>{
      'productId': instance.productId,
      'paidQuantity': instance.paidQuantity,
    };

SubmitOrderRequestDto _$SubmitOrderRequestDtoFromJson(
  Map<String, dynamic> json,
) => SubmitOrderRequestDto(
  items: (json['items'] as List<dynamic>)
      .map((e) => SubmitOrderItemDto.fromJson(e as Map<String, dynamic>))
      .toList(),
);

Map<String, dynamic> _$SubmitOrderRequestDtoToJson(
  SubmitOrderRequestDto instance,
) => <String, dynamic>{'items': instance.items.map((e) => e.toJson()).toList()};
