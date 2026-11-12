import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy/domain/entities/catalog/catalog_enums.dart';
import 'package:pharmacy/domain/entities/catalog/catalog_product.dart';
import 'package:pharmacy/domain/entities/orders/most_requested_page.dart';
import 'package:pharmacy/domain/entities/orders/pharmacy_order.dart';
import 'package:pharmacy/domain/failure/failure.dart';
import 'package:pharmacy/domain/repositories/order_repository.dart';
import 'package:pharmacy/domain/usecase/orders/list_most_requested_use_case.dart';

void main() {
  test('the page request is forwarded and the server order stays', () async {
    final _RecordingOrderRepository repository = _RecordingOrderRepository(
      page: MostRequestedPage(
        items: [
          MostRequestedProduct(
            product: _product(id: 2, name: 'ب'),
            requestedQuantity: 8,
          ),
          MostRequestedProduct(
            product: _product(id: 1, name: 'أ'),
            requestedQuantity: 3,
          ),
        ],
        total: 2,
        limit: 5,
        offset: 20,
      ),
    );
    final result = await ListMostRequestedUseCase(repository)(
      limit: 5,
      offset: 20,
    );
    expect(repository.limit, 5);
    expect(repository.offset, 20);
    expect(
      result.fold(
        (_) => <String>[],
        (page) => [for (final item in page.items) item.product.name],
      ),
      ['ب', 'أ'],
    );
  });

  test('a page larger than the server maximum is cut to 100', () async {
    final _RecordingOrderRepository repository = _RecordingOrderRepository(
      page: const MostRequestedPage.empty(),
    );
    await ListMostRequestedUseCase(repository)(limit: 500, offset: -4);
    expect(repository.limit, 100);
    expect(repository.offset, 0);
  });
}

class _RecordingOrderRepository implements OrderRepository {
  _RecordingOrderRepository({required this.page});

  final MostRequestedPage page;
  int? limit;
  int? offset;

  @override
  Future<Either<Failure, MostRequestedPage>> listMostRequested({
    required int limit,
    required int offset,
  }) async {
    this.limit = limit;
    this.offset = offset;
    return Right(page);
  }

  @override
  Future<Either<Failure, List<PharmacyOrder>>> listOrders() async {
    return const Right([]);
  }

  @override
  Future<Either<Failure, PharmacyOrder>> readOrder(int id) async {
    return const Left(ServerFailure('unused'));
  }
}

CatalogProduct _product({required int id, required String name}) {
  return CatalogProduct(
    id: id,
    name: name,
    barcode: '6281000000001',
    manufacturerName: 'ابن الهيثم',
    activeIngredient: 'Paracetamol',
    imageUrl: null,
    category: ProductCategory.nationalMedicine,
    saleUnit: SaleUnit.pack,
    availability: ProductAvailability.available,
    status: ProductStatus.active,
    invoiceCurrency: InvoiceCurrency.syp,
    pharmacyUnitPrice: '15000.00',
    consumerUnitPrice: '20000.00',
    minimumOrderQuantity: 1,
    maximumOrderQuantity: 20,
    availableQuantity: 16,
    limitedQuantity: false,
    offerActive: false,
    offerPaidUnits: null,
    offerFreeUnits: null,
    offerStartsAt: null,
    offerEndsAt: null,
  );
}
