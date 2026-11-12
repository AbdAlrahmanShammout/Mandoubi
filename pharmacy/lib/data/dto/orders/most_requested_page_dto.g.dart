// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'most_requested_page_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MostRequestedProductDto _$MostRequestedProductDtoFromJson(
  Map<String, dynamic> json,
) => MostRequestedProductDto(
  requestedQuantity: (json['requestedQuantity'] as num).toInt(),
  product: PharmacyProductDto.fromJson(json['product'] as Map<String, dynamic>),
);

Map<String, dynamic> _$MostRequestedProductDtoToJson(
  MostRequestedProductDto instance,
) => <String, dynamic>{
  'requestedQuantity': instance.requestedQuantity,
  'product': instance.product,
};

MostRequestedPageDto _$MostRequestedPageDtoFromJson(
  Map<String, dynamic> json,
) => MostRequestedPageDto(
  items: (json['items'] as List<dynamic>)
      .map((e) => MostRequestedProductDto.fromJson(e as Map<String, dynamic>))
      .toList(),
  total: (json['total'] as num).toInt(),
  limit: (json['limit'] as num).toInt(),
  offset: (json['offset'] as num).toInt(),
);

Map<String, dynamic> _$MostRequestedPageDtoToJson(
  MostRequestedPageDto instance,
) => <String, dynamic>{
  'items': instance.items,
  'total': instance.total,
  'limit': instance.limit,
  'offset': instance.offset,
};
