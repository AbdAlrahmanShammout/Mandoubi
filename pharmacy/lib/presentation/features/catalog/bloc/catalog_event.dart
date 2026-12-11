import 'dart:async';

import 'package:pharmacy/domain/entities/catalog/catalog_enums.dart';

/// Catalog search, paging, and product detail.
sealed class CatalogEvent {
  const CatalogEvent();
}

/// Runs a server search. An empty [search] with a [category] lists that category.
final class CatalogSearchRequested extends CatalogEvent {
  const CatalogSearchRequested({
    this.search = '',
    this.category,
    this.offset = 0,
  });

  final String search;
  final ProductCategory? category;
  final int offset;
}

/// Opens one product. Unavailable products stay readable.
final class CatalogProductOpened extends CatalogEvent {
  const CatalogProductOpened(this.id);

  final int id;
}

/// Returns from detail to the list, or from the list to the categories.
final class CatalogStepBack extends CatalogEvent {
  const CatalogStepBack();
}

/// Reloads the current results page or the open product.
final class CatalogRefreshRequested extends CatalogEvent {
  const CatalogRefreshRequested(this.done);

  final Completer<void> done;
}
