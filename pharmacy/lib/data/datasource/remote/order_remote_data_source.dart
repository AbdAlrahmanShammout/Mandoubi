import 'package:injectable/injectable.dart';
import 'package:pharmacy/data/datasource/remote/catalog_api_client.dart';
import 'package:pharmacy/data/datasource/remote/order_api_client.dart';
import 'package:pharmacy/data/dto/orders/most_requested_page_dto.dart';
import 'package:pharmacy/data/dto/orders/pharmacy_order_dto.dart';

/// Reads submitted orders and the server ranking of requested products.
@lazySingleton
class OrderRemoteDataSource {
  OrderRemoteDataSource(this._orders, this._catalog);

  final OrderApiClient _orders;
  final CatalogApiClient _catalog;

  Future<List<PharmacyOrderDto>> listOrders() {
    return _orders.list();
  }

  Future<PharmacyOrderDto> readOrder(int id) {
    return _orders.read(id);
  }

  Future<MostRequestedPageDto> listMostRequested({
    required int limit,
    required int offset,
  }) {
    return _catalog.listMostRequested(limit: limit, offset: offset);
  }
}
