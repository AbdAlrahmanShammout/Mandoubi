import 'package:dartz/dartz.dart';
import 'package:pharmacy/domain/entities/catalog/catalog_enums.dart';
import 'package:pharmacy/domain/entities/catalog/catalog_page.dart';
import 'package:pharmacy/domain/entities/catalog/catalog_product.dart';
import 'package:pharmacy/domain/failure/failure.dart';

/// Pharmacy catalog search and product detail. The app never calls the admin catalog.
abstract class CatalogRepository {
  /// Searches active products. [search] and [category] are applied before the page is cut.
  Future<Either<Failure, CatalogProductPage>> search({
    required int limit,
    required int offset,
    String? search,
    ProductCategory? category,
  });

  /// Reads one product, including a disabled product, so an old line can still resolve it.
  Future<Either<Failure, CatalogProduct>> readProduct(int id);
}
