import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:pharmacy/data/datasource/remote/catalog_remote_data_source.dart';
import 'package:pharmacy/data/network/dio_failure_mapper.dart';
import 'package:pharmacy/domain/entities/catalog/catalog_enums.dart';
import 'package:pharmacy/domain/entities/catalog/catalog_page.dart';
import 'package:pharmacy/domain/entities/catalog/catalog_product.dart';
import 'package:pharmacy/domain/failure/failure.dart';
import 'package:pharmacy/domain/repositories/catalog_repository.dart';

/// Loads the catalog from pharmacy-api and maps it into domain products.
@LazySingleton(as: CatalogRepository)
class CatalogRepositoryImpl implements CatalogRepository {
  CatalogRepositoryImpl(this._remoteDataSource);

  final CatalogRemoteDataSource _remoteDataSource;

  @override
  Future<Either<Failure, CatalogProductPage>> search({
    required int limit,
    required int offset,
    String? search,
    ProductCategory? category,
  }) async {
    try {
      final page = await _remoteDataSource.search(
        limit: limit,
        offset: offset,
        search: search,
        category: category?.apiValue,
      );
      return Right(page.toEntity());
    } on DioException catch (error) {
      return Left(mapDioFailure(error));
    } on FormatException {
      return const Left(ServerFailure('تعذر قراءة المنتجات'));
    }
  }

  @override
  Future<Either<Failure, CatalogProduct>> readProduct(int id) async {
    try {
      final product = await _remoteDataSource.readProduct(id);
      return Right(product.toEntity());
    } on DioException catch (error) {
      return Left(mapDioFailure(error));
    } on FormatException {
      return const Left(ServerFailure('تعذر قراءة المنتج'));
    }
  }
}
