import 'package:json_annotation/json_annotation.dart';
import 'package:pharmacy/data/dto/catalog/pharmacy_product_dto.dart';
import 'package:pharmacy/domain/entities/orders/most_requested_page.dart';

part 'most_requested_page_dto.g.dart';

/// One ranked product from `GET /pharmacy/products/most-requested`.
@JsonSerializable()
class MostRequestedProductDto {
  const MostRequestedProductDto({
    required this.requestedQuantity,
    required this.product,
  });

  final int requestedQuantity;
  final PharmacyProductDto product;

  factory MostRequestedProductDto.fromJson(Map<String, dynamic> json) {
    return _$MostRequestedProductDtoFromJson(json);
  }

  Map<String, dynamic> toJson() => _$MostRequestedProductDtoToJson(this);

  MostRequestedProduct toEntity() {
    return MostRequestedProduct(
      product: product.toEntity(),
      requestedQuantity: requestedQuantity,
    );
  }
}

/// A server page. Ranking stays the order of [items].
@JsonSerializable()
class MostRequestedPageDto {
  const MostRequestedPageDto({
    required this.items,
    required this.total,
    required this.limit,
    required this.offset,
  });

  final List<MostRequestedProductDto> items;
  final int total;
  final int limit;
  final int offset;

  factory MostRequestedPageDto.fromJson(Map<String, dynamic> json) {
    return _$MostRequestedPageDtoFromJson(json);
  }

  Map<String, dynamic> toJson() => _$MostRequestedPageDtoToJson(this);

  MostRequestedPage toEntity() {
    return MostRequestedPage(
      items: [
        for (final MostRequestedProductDto item in items) item.toEntity(),
      ],
      total: total,
      limit: limit,
      offset: offset,
    );
  }
}
