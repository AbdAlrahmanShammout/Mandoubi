import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import 'package:pharmacy/domain/entities/catalog/catalog_enums.dart';
import 'package:pharmacy/domain/entities/catalog/catalog_page.dart';
import 'package:pharmacy/domain/failure/failure.dart';
import 'package:pharmacy/domain/repositories/catalog_repository.dart';

/// Asks the pharmacy API for one catalog page. The device does not filter the list.
@lazySingleton
class SearchCatalogUseCase {
  SearchCatalogUseCase(this._repository);

  final CatalogRepository _repository;
  static const int pageSize = 20;
  static const int maximumSearchLength = 80;

  Future<Either<Failure, CatalogProductPage>> call({
    String search = '',
    ProductCategory? category,
    int offset = 0,
  }) {
    final String trimmed = search.trim();
    if (trimmed.length > maximumSearchLength) {
      return Future.value(const Left(ValidationFailure('نص البحث طويل')));
    }
    return _repository.search(
      search: trimmed.isEmpty ? null : trimmed,
      category: category,
      limit: pageSize,
      offset: offset,
    );
  }
}
