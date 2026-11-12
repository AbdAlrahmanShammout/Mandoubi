import 'package:injectable/injectable.dart';
import 'package:pharmacy/data/datasource/remote/catalog_api_client.dart';
import 'package:pharmacy/data/dto/catalog/pharmacy_product_dto.dart';
import 'package:pharmacy/data/dto/catalog/pharmacy_product_page_dto.dart';

/// Remote calls for the pharmacy catalog.
@lazySingleton
class CatalogRemoteDataSource {
  CatalogRemoteDataSource(this._apiClient);

  final CatalogApiClient _apiClient;

  Future<PharmacyProductPageDto> search({
    required int limit,
    required int offset,
    String? search,
    String? category,
  }) {
    return _apiClient.search(
      limit: limit,
      offset: offset,
      search: search,
      category: category,
    );
  }

  Future<PharmacyProductDto> readProduct(int id) {
    return _apiClient.readProduct(id);
  }
}
