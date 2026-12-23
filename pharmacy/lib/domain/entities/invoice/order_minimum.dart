import 'package:pharmacy/domain/entities/catalog/catalog_enums.dart';
import 'package:pharmacy/domain/entities/invoice/category_order_minimum.dart';

/// Floors each category invoice must exceed.
class OrderMinimum {
  const OrderMinimum(this.items);

  /// Zero floors for every category. Any positive amount is enough.
  factory OrderMinimum.open() {
    return OrderMinimum([
      for (final ProductCategory category in ProductCategory.values)
        CategoryOrderMinimum(
          category: category,
          minimumSyp: '0.00',
          minimumUsd: '0.00',
        ),
    ]);
  }

  final List<CategoryOrderMinimum> items;

  /// Floors of one category. Missing rows stay open.
  CategoryOrderMinimum forCategory(ProductCategory category) {
    for (final CategoryOrderMinimum item in items) {
      if (item.category == category) {
        return item;
      }
    }
    return CategoryOrderMinimum(
      category: category,
      minimumSyp: '0.00',
      minimumUsd: '0.00',
    );
  }
}
