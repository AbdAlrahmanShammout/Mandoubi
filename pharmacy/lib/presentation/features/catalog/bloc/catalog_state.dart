import 'package:pharmacy/domain/entities/catalog/catalog_enums.dart';
import 'package:pharmacy/domain/entities/catalog/catalog_page.dart';
import 'package:pharmacy/domain/entities/catalog/catalog_product.dart';

/// Which catalog surface is visible inside the products tab.
enum CatalogSurface { browse, results, detail }

/// Search progress for the pharmacy catalog.
class CatalogState {
  const CatalogState({
    this.surface = CatalogSurface.browse,
    this.search = '',
    this.category,
    this.page,
    this.product,
    this.isLoading = false,
    this.error,
  });

  final CatalogSurface surface;
  final String search;
  final ProductCategory? category;
  final CatalogProductPage? page;
  final CatalogProduct? product;
  final bool isLoading;
  final String? error;

  CatalogState copyWith({
    CatalogSurface? surface,
    String? search,
    ProductCategory? category,
    CatalogProductPage? page,
    CatalogProduct? product,
    bool? isLoading,
    String? error,
    bool clearCategory = false,
    bool clearError = false,
    bool clearProduct = false,
  }) {
    return CatalogState(
      surface: surface ?? this.surface,
      search: search ?? this.search,
      category: clearCategory ? null : category ?? this.category,
      page: page ?? this.page,
      product: clearProduct ? null : product ?? this.product,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : error ?? this.error,
    );
  }
}
