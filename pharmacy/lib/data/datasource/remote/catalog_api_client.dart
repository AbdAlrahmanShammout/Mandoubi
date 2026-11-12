import 'package:dio/dio.dart';
import 'package:pharmacy/data/dto/catalog/pharmacy_product_dto.dart';
import 'package:pharmacy/data/dto/catalog/pharmacy_product_page_dto.dart';
import 'package:pharmacy/data/dto/orders/most_requested_page_dto.dart';
import 'package:retrofit/retrofit.dart';

part 'catalog_api_client.g.dart';

/// Pharmacy catalog routes. Admin product routes are not declared here.
@RestApi()
abstract class CatalogApiClient {
  factory CatalogApiClient(Dio dio, {String baseUrl}) = _CatalogApiClient;

  @GET('/pharmacy/products')
  Future<PharmacyProductPageDto> search({
    @Query('limit') required int limit,
    @Query('offset') required int offset,
    @Query('search') String? search,
    @Query('category') String? category,
  });

  @GET('/pharmacy/products/most-requested')
  Future<MostRequestedPageDto> listMostRequested({
    @Query('limit') required int limit,
    @Query('offset') required int offset,
  });

  @GET('/pharmacy/products/{id}')
  Future<PharmacyProductDto> readProduct(@Path('id') int id);
}
