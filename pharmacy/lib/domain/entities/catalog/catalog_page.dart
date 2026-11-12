import 'package:pharmacy/domain/entities/catalog/catalog_product.dart';

/// One server page of the pharmacy catalog.
class CatalogProductPage {
  const CatalogProductPage({
    required this.items,
    required this.total,
    required this.limit,
    required this.offset,
  });

  final List<CatalogProduct> items;
  final int total;
  final int limit;
  final int offset;

  bool get hasPrevious => offset > 0;

  bool get hasNext => offset + items.length < total;
}
