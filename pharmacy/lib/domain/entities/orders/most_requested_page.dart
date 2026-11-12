import 'package:pharmacy/domain/entities/catalog/catalog_product.dart';

/// A catalog product ranked by the paid quantity this pharmacy has requested.
class MostRequestedProduct {
  const MostRequestedProduct({
    required this.product,
    required this.requestedQuantity,
  });

  final CatalogProduct product;
  final int requestedQuantity;
}

/// One server page of most-requested products. The device does not re-rank it.
class MostRequestedPage {
  const MostRequestedPage({
    required this.items,
    required this.total,
    required this.limit,
    required this.offset,
  });

  const MostRequestedPage.empty()
    : items = const [],
      total = 0,
      limit = 0,
      offset = 0;

  final List<MostRequestedProduct> items;
  final int total;
  final int limit;
  final int offset;

  bool get isEmpty => items.isEmpty;
}
