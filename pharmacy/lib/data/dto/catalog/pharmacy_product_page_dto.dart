import 'package:json_annotation/json_annotation.dart';
import 'package:pharmacy/data/dto/catalog/pharmacy_product_dto.dart';
import 'package:pharmacy/domain/entities/catalog/catalog_page.dart';

part 'pharmacy_product_page_dto.g.dart';

/// Paged catalog payload: items, total, limit, and offset.
@JsonSerializable()
class PharmacyProductPageDto {
  const PharmacyProductPageDto({
    required this.items,
    required this.total,
    required this.limit,
    required this.offset,
  });

  final List<PharmacyProductDto> items;
  final int total;
  final int limit;
  final int offset;

  factory PharmacyProductPageDto.fromJson(Map<String, dynamic> json) {
    return _$PharmacyProductPageDtoFromJson(json);
  }

  Map<String, dynamic> toJson() => _$PharmacyProductPageDtoToJson(this);

  CatalogProductPage toEntity() {
    return CatalogProductPage(
      items: items.map((PharmacyProductDto item) => item.toEntity()).toList(),
      total: total,
      limit: limit,
      offset: offset,
    );
  }
}
