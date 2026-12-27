import 'package:json_annotation/json_annotation.dart';
import 'package:pharmacy/domain/entities/catalog/catalog_enums.dart';
import 'package:pharmacy/domain/entities/catalog/catalog_product.dart';

part 'pharmacy_product_dto.g.dart';

/// One product from `GET /pharmacy/products` or `GET /pharmacy/products/:id`.
@JsonSerializable()
class PharmacyProductDto {
  const PharmacyProductDto({
    required this.id,
    required this.name,
    required this.barcode,
    required this.manufacturerName,
    required this.activeIngredient,
    this.description = '',
    required this.imageUrl,
    required this.category,
    required this.availability,
    required this.status,
    required this.invoiceCurrency,
    required this.pharmacyUnitPrice,
    required this.consumerUnitPrice,
    required this.minimumOrderQuantity,
    required this.maximumOrderQuantity,
    required this.availableQuantity,
    required this.limitedQuantity,
    required this.offerActive,
    required this.offerPaidUnits,
    required this.offerFreeUnits,
    required this.offerStartsAt,
    required this.offerEndsAt,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final String name;
  final String barcode;
  final String manufacturerName;
  final String activeIngredient;
  final String description;
  final String? imageUrl;
  final String category;
  final String availability;
  final String status;
  final String invoiceCurrency;
  final String pharmacyUnitPrice;
  final String consumerUnitPrice;
  final int minimumOrderQuantity;
  final int maximumOrderQuantity;
  final int availableQuantity;
  final bool limitedQuantity;
  final bool offerActive;
  final int? offerPaidUnits;
  final int? offerFreeUnits;
  final DateTime? offerStartsAt;
  final DateTime? offerEndsAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory PharmacyProductDto.fromJson(Map<String, dynamic> json) {
    return _$PharmacyProductDtoFromJson(json);
  }

  Map<String, dynamic> toJson() => _$PharmacyProductDtoToJson(this);

  CatalogProduct toEntity() {
    return CatalogProduct(
      id: id,
      name: name,
      barcode: barcode,
      manufacturerName: manufacturerName,
      activeIngredient: activeIngredient,
      description: description,
      imageUrl: imageUrl,
      category: _required(ProductCategory.fromApi(category), category),
      availability: _required(
        ProductAvailability.fromApi(availability),
        availability,
      ),
      status: _required(ProductStatus.fromApi(status), status),
      invoiceCurrency: _required(
        InvoiceCurrency.fromApi(invoiceCurrency),
        invoiceCurrency,
      ),
      pharmacyUnitPrice: pharmacyUnitPrice,
      consumerUnitPrice: consumerUnitPrice,
      minimumOrderQuantity: minimumOrderQuantity,
      maximumOrderQuantity: maximumOrderQuantity,
      availableQuantity: availableQuantity,
      limitedQuantity: limitedQuantity,
      offerActive: offerActive,
      offerPaidUnits: offerPaidUnits,
      offerFreeUnits: offerFreeUnits,
      offerStartsAt: offerStartsAt,
      offerEndsAt: offerEndsAt,
    );
  }
}

T _required<T>(T? value, String raw) {
  if (value == null) {
    throw FormatException('Unknown catalog value $raw');
  }
  return value;
}
