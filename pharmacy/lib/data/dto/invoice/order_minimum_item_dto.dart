import 'package:pharmacy/domain/entities/catalog/catalog_enums.dart';
import 'package:pharmacy/domain/entities/invoice/category_order_minimum.dart';

/// Floors of one category returned by `GET /pharmacy/order-minimum`.
class OrderMinimumItemDto {
  const OrderMinimumItemDto({
    required this.category,
    required this.minimumSyp,
    required this.minimumUsd,
  });

  final ProductCategory category;
  final String minimumSyp;
  final String minimumUsd;

  factory OrderMinimumItemDto.fromJson(Map<String, dynamic> json) {
    final Object? category = json['category'];
    final Object? minimumSyp = json['minimumSyp'];
    final Object? minimumUsd = json['minimumUsd'];
    if (category is! String || minimumSyp is! String || minimumUsd is! String) {
      throw const FormatException('Order minimum');
    }
    final ProductCategory? parsed = ProductCategory.fromApi(category);
    if (parsed == null) {
      throw const FormatException('Order minimum');
    }
    return OrderMinimumItemDto(
      category: parsed,
      minimumSyp: minimumSyp,
      minimumUsd: minimumUsd,
    );
  }

  CategoryOrderMinimum toEntity() {
    return CategoryOrderMinimum(
      category: category,
      minimumSyp: minimumSyp,
      minimumUsd: minimumUsd,
    );
  }
}
