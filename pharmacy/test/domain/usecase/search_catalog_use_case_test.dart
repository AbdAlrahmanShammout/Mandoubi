import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy/domain/entities/catalog/catalog_enums.dart';
import 'package:pharmacy/domain/entities/catalog/catalog_page.dart';
import 'package:pharmacy/domain/entities/catalog/catalog_product.dart';
import 'package:pharmacy/domain/failure/failure.dart';
import 'package:pharmacy/domain/repositories/catalog_repository.dart';
import 'package:pharmacy/domain/usecase/catalog/search_catalog_use_case.dart';

void main() {
  test('sends the trimmed search and category to the repository', () async {
    final _RecordingCatalogRepository repository =
        _RecordingCatalogRepository();
    final result = await SearchCatalogUseCase(repository).call(
      search: '  بارا ',
      category: ProductCategory.nationalMedicine,
      offset: 20,
    );
    expect(result.isRight(), isTrue);
    expect(repository.searchText, 'بارا');
    expect(repository.category, ProductCategory.nationalMedicine);
    expect(repository.limit, 20);
    expect(repository.offset, 20);
  });

  test('rejects a search longer than the server allows', () async {
    final _RecordingCatalogRepository repository =
        _RecordingCatalogRepository();
    final result = await SearchCatalogUseCase(
      repository,
    ).call(search: 'ا' * 81);
    expect(result.isLeft(), isTrue);
    expect(repository.calls, 0);
  });
}

class _RecordingCatalogRepository implements CatalogRepository {
  int calls = 0;
  String? searchText;
  ProductCategory? category;
  int limit = 0;
  int offset = 0;

  @override
  Future<Either<Failure, CatalogProductPage>> search({
    required int limit,
    required int offset,
    String? search,
    ProductCategory? category,
  }) async {
    calls += 1;
    searchText = search;
    this.category = category;
    this.limit = limit;
    this.offset = offset;
    return const Right(CatalogProductPage(items: [], total: 0, limit: 20, offset: 0));
  }

  @override
  Future<Either<Failure, CatalogProduct>> readProduct(int id) async {
    throw UnimplementedError();
  }
}
