import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import 'package:pharmacy/domain/entities/catalog/catalog_product.dart';
import 'package:pharmacy/domain/failure/failure.dart';
import 'package:pharmacy/domain/repositories/catalog_repository.dart';

/// Loads one catalog product by id.
@lazySingleton
class ReadCatalogProductUseCase {
  ReadCatalogProductUseCase(this._repository);

  final CatalogRepository _repository;

  Future<Either<Failure, CatalogProduct>> call(int id) {
    return _repository.readProduct(id);
  }
}
