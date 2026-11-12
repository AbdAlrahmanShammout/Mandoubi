// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pharmacy_product_page_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PharmacyProductPageDto _$PharmacyProductPageDtoFromJson(
  Map<String, dynamic> json,
) => PharmacyProductPageDto(
  items: (json['items'] as List<dynamic>)
      .map((e) => PharmacyProductDto.fromJson(e as Map<String, dynamic>))
      .toList(),
  total: (json['total'] as num).toInt(),
  limit: (json['limit'] as num).toInt(),
  offset: (json['offset'] as num).toInt(),
);

Map<String, dynamic> _$PharmacyProductPageDtoToJson(
  PharmacyProductPageDto instance,
) => <String, dynamic>{
  'items': instance.items,
  'total': instance.total,
  'limit': instance.limit,
  'offset': instance.offset,
};
