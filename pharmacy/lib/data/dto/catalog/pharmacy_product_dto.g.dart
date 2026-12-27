// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pharmacy_product_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PharmacyProductDto _$PharmacyProductDtoFromJson(Map<String, dynamic> json) =>
    PharmacyProductDto(
      id: (json['id'] as num).toInt(),
      name: json['name'] as String,
      barcode: json['barcode'] as String,
      manufacturerName: json['manufacturerName'] as String,
      activeIngredient: json['activeIngredient'] as String,
      description: json['description'] as String? ?? '',
      imageUrl: json['imageUrl'] as String?,
      category: json['category'] as String,
      availability: json['availability'] as String,
      status: json['status'] as String,
      invoiceCurrency: json['invoiceCurrency'] as String,
      pharmacyUnitPrice: json['pharmacyUnitPrice'] as String,
      consumerUnitPrice: json['consumerUnitPrice'] as String,
      minimumOrderQuantity: (json['minimumOrderQuantity'] as num).toInt(),
      maximumOrderQuantity: (json['maximumOrderQuantity'] as num).toInt(),
      availableQuantity: (json['availableQuantity'] as num).toInt(),
      limitedQuantity: json['limitedQuantity'] as bool,
      offerActive: json['offerActive'] as bool,
      offerPaidUnits: (json['offerPaidUnits'] as num?)?.toInt(),
      offerFreeUnits: (json['offerFreeUnits'] as num?)?.toInt(),
      offerStartsAt: json['offerStartsAt'] == null
          ? null
          : DateTime.parse(json['offerStartsAt'] as String),
      offerEndsAt: json['offerEndsAt'] == null
          ? null
          : DateTime.parse(json['offerEndsAt'] as String),
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );

Map<String, dynamic> _$PharmacyProductDtoToJson(PharmacyProductDto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'barcode': instance.barcode,
      'manufacturerName': instance.manufacturerName,
      'activeIngredient': instance.activeIngredient,
      'description': instance.description,
      'imageUrl': instance.imageUrl,
      'category': instance.category,
      'availability': instance.availability,
      'status': instance.status,
      'invoiceCurrency': instance.invoiceCurrency,
      'pharmacyUnitPrice': instance.pharmacyUnitPrice,
      'consumerUnitPrice': instance.consumerUnitPrice,
      'minimumOrderQuantity': instance.minimumOrderQuantity,
      'maximumOrderQuantity': instance.maximumOrderQuantity,
      'availableQuantity': instance.availableQuantity,
      'limitedQuantity': instance.limitedQuantity,
      'offerActive': instance.offerActive,
      'offerPaidUnits': instance.offerPaidUnits,
      'offerFreeUnits': instance.offerFreeUnits,
      'offerStartsAt': instance.offerStartsAt?.toIso8601String(),
      'offerEndsAt': instance.offerEndsAt?.toIso8601String(),
      'createdAt': instance.createdAt.toIso8601String(),
      'updatedAt': instance.updatedAt.toIso8601String(),
    };
