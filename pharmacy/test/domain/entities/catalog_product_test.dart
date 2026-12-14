import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy/domain/entities/catalog/catalog_enums.dart';
import 'package:pharmacy/domain/entities/catalog/catalog_product.dart';

void main() {
  test('an unavailable or disabled product cannot be ordered', () {
    expect(
      _product(availability: ProductAvailability.unavailable).canOrder,
      isFalse,
    );
    expect(_product(status: ProductStatus.disabled).canOrder, isFalse);
    expect(_product().canOrder, isTrue);
  });

  test('the offer is in force only inside its window', () {
    final CatalogProduct product = _product(
      offerActive: true,
      offerPaidUnits: 4,
      offerFreeUnits: 1,
      offerStartsAt: DateTime.utc(2026, 11, 1),
      offerEndsAt: DateTime.utc(2026, 11, 30),
    );
    expect(product.isOfferInForceAt(DateTime.utc(2026, 11, 13)), isTrue);
    expect(product.isOfferInForceAt(DateTime.utc(2026, 12, 2)), isFalse);
    expect(
      _product(offerActive: true).isOfferInForceAt(DateTime.utc(2026, 11, 13)),
      isFalse,
    );
  });

  test('free units count complete paid groups only', () {
    final DateTime now = DateTime.utc(2026, 11, 13);
    final CatalogProduct buyFive = _product(
      offerActive: true,
      offerPaidUnits: 5,
      offerFreeUnits: 1,
      offerStartsAt: DateTime.utc(2026, 11, 1),
      offerEndsAt: DateTime.utc(2026, 11, 30),
    );
    expect(buyFive.freeQuantityFor(15, now), 3);
    expect(buyFive.freeQuantityFor(4, now), 0);
    expect(buyFive.freeQuantityFor(0, now), 0);
    final CatalogProduct buyFour = _product(
      offerActive: true,
      offerPaidUnits: 4,
      offerFreeUnits: 1,
      offerStartsAt: DateTime.utc(2026, 11, 1),
      offerEndsAt: DateTime.utc(2026, 11, 30),
    );
    expect(buyFour.freeQuantityFor(4, now), 1);
    expect(buyFour.freeQuantityFor(15, DateTime.utc(2026, 12, 2)), 0);
  });
}

CatalogProduct _product({
  ProductAvailability availability = ProductAvailability.available,
  ProductStatus status = ProductStatus.active,
  bool offerActive = false,
  int? offerPaidUnits,
  int? offerFreeUnits,
  DateTime? offerStartsAt,
  DateTime? offerEndsAt,
}) {
  return CatalogProduct(
    id: 1,
    name: 'باراسيتامول 500',
    barcode: '6281000000001',
    manufacturerName: 'ابن الهيثم',
    activeIngredient: 'Paracetamol',
    imageUrl: null,
    category: ProductCategory.nationalMedicine,
    availability: availability,
    status: status,
    invoiceCurrency: InvoiceCurrency.syp,
    pharmacyUnitPrice: '15000.00',
    consumerUnitPrice: '20000.00',
    minimumOrderQuantity: 1,
    maximumOrderQuantity: 20,
    availableQuantity: 16,
    limitedQuantity: true,
    offerActive: offerActive,
    offerPaidUnits: offerPaidUnits,
    offerFreeUnits: offerFreeUnits,
    offerStartsAt: offerStartsAt,
    offerEndsAt: offerEndsAt,
  );
}
