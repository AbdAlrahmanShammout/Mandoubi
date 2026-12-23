import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy/domain/entities/catalog/catalog_enums.dart';
import 'package:pharmacy/domain/entities/catalog/catalog_product.dart';
import 'package:pharmacy/domain/entities/invoice/category_order_minimum.dart';
import 'package:pharmacy/domain/entities/invoice/money_amount.dart';
import 'package:pharmacy/domain/entities/invoice/order_minimum.dart';
import 'package:pharmacy/domain/entities/invoice/working_invoice.dart';
import 'package:pharmacy/domain/entities/invoice/working_invoice_line.dart';
import 'package:pharmacy/domain/failure/failure.dart';

void main() {
  final DateTime now = DateTime.utc(2026, 11, 13);

  test('an invoice clears when either currency total is above its category floor', () {
    final WorkingInvoice syp = _right(
      const WorkingInvoice.empty().addProduct(
        _product(pharmacyUnitPrice: '150000.00'),
      ),
    );
    final OrderMinimum floors = OrderMinimum([
      const CategoryOrderMinimum(
        category: ProductCategory.nationalMedicine,
        minimumSyp: '100000.00',
        minimumUsd: '10.00',
      ),
      const CategoryOrderMinimum(
        category: ProductCategory.foreignMedicine,
        minimumSyp: '100000.00',
        minimumUsd: '10.00',
      ),
      const CategoryOrderMinimum(
        category: ProductCategory.accessory,
        minimumSyp: '50000.00',
        minimumUsd: '5.00',
      ),
    ]);
    expect(syp.clearsMinimum(floors), isTrue);
    final WorkingInvoice exact = _right(
      const WorkingInvoice.empty().addProduct(
        _product(pharmacyUnitPrice: '100000.00'),
      ),
    );
    expect(exact.clearsMinimum(floors), isFalse);
    final WorkingInvoice dollars = _right(
      const WorkingInvoice.empty().addProduct(
        _product(
          currency: InvoiceCurrency.usd,
          pharmacyUnitPrice: '15.00',
        ),
      ),
    );
    expect(dollars.clearsMinimum(floors), isTrue);
  });

  test('an order stays blocked when one category invoice is under its floor', () {
    final WorkingInvoice mixed = _right(
      _right(
        const WorkingInvoice.empty().addProduct(
          _product(pharmacyUnitPrice: '150000.00'),
        ),
      ).addProduct(
        _product(
          id: 2,
          category: ProductCategory.accessory,
          pharmacyUnitPrice: '1000.00',
        ),
      ),
    );
    final OrderMinimum floors = OrderMinimum([
      const CategoryOrderMinimum(
        category: ProductCategory.nationalMedicine,
        minimumSyp: '100000.00',
        minimumUsd: '10.00',
      ),
      const CategoryOrderMinimum(
        category: ProductCategory.accessory,
        minimumSyp: '50000.00',
        minimumUsd: '5.00',
      ),
    ]);
    expect(mixed.clearsMinimum(floors), isFalse);
    expect(mixed.unclearedCategories(floors), [ProductCategory.accessory]);
  });

  test('money rounds half up and keeps two fraction digits', () {
    expect(MoneyAmount.multiply('1.005', 1), '1.01');
    expect(MoneyAmount.multiply('1.004', 1), '1.00');
    expect(MoneyAmount.multiply('10.50', 3), '31.50');
    expect(MoneyAmount.sum(['15000.00', '20000.50']), '35000.50');
  });

  test(
    'a new line starts at the minimum and a second add raises paid quantity',
    () {
      final WorkingInvoice first = _right(
        const WorkingInvoice.empty().addProduct(
          _product(minimumOrderQuantity: 4),
        ),
      );
      expect(first.lineCount, 1);
      expect(first.lines.single.paidQuantity, 4);
      final WorkingInvoice second = _right(first.addProduct(_product()));
      expect(second.lineCount, 1);
      expect(second.lines.single.paidQuantity, 5);
    },
  );

  test(
    'paid quantity stops at the maximum and free units stay out of the amount',
    () {
      final WorkingInvoice invoice = _right(
        const WorkingInvoice.empty().addProduct(
          _product(maximumOrderQuantity: 4, offer: true),
        ),
      );
      final WorkingInvoice atMax = _right(
        invoice.changePaidQuantity(productId: 1, paidQuantity: 99),
      );
      final WorkingInvoiceLine line = atMax.lines.single;
      expect(line.paidQuantity, 4);
      expect(line.freeQuantityAt(now), 1);
      expect(line.totalQuantityAt(now), 5);
      expect(line.lineAmount, '60000.00');
      expect(
        atMax
            .addProduct(_product(maximumOrderQuantity: 4, offer: true))
            .isLeft(),
        isTrue,
      );
    },
  );

  test('free quantity is zero when the offer window has closed', () {
    final WorkingInvoiceLine line = WorkingInvoiceLine(
      product: _product(offer: true, offerEndsAt: DateTime.utc(2026, 11, 1)),
      paidQuantity: 8,
    );
    expect(line.freeQuantityAt(now), 0);
    expect(line.totalQuantityAt(now), 8);
  });

  test(
    'stock warning uses paid plus free and totals stay split by currency',
    () {
      final WorkingInvoice withOffer = _right(
        const WorkingInvoice.empty().addProduct(
          _product(availableQuantity: 4, offer: true),
        ),
      );
      final WorkingInvoice national = _right(
        withOffer.changePaidQuantity(productId: 1, paidQuantity: 4),
      );
      expect(national.lines.single.exceedsStockAt(now), isTrue);
      final WorkingInvoice mixed = _right(
        national.addProduct(
          _product(
            id: 2,
            category: ProductCategory.foreignMedicine,
            currency: InvoiceCurrency.usd,
            pharmacyUnitPrice: '10.50',
          ),
        ),
      );
      expect(mixed.hasStockWarningAt(now), isTrue);
      expect(mixed.totals.map((total) => total.currency).toList(), [
        InvoiceCurrency.syp,
        InvoiceCurrency.usd,
      ]);
      expect(mixed.totals.map((total) => total.amount).toList(), [
        '60000.00',
        '10.50',
      ]);
      expect(mixed.groups.map((group) => group.category).toList(), [
        ProductCategory.nationalMedicine,
        ProductCategory.foreignMedicine,
      ]);
    },
  );

  test('an unavailable product and a 101st line are refused', () {
    expect(
      const WorkingInvoice.empty()
          .addProduct(_product(availability: ProductAvailability.unavailable))
          .isLeft(),
      isTrue,
    );
    WorkingInvoice invoice = const WorkingInvoice.empty();
    for (var id = 1; id <= WorkingInvoice.maxLines; id++) {
      invoice = _right(invoice.addProduct(_product(id: id)));
    }
    final Either<Failure, WorkingInvoice> overflow = invoice.addProduct(
      _product(id: 101),
    );
    expect(
      overflow.fold((Failure failure) => failure.message, (_) => ''),
      'الفاتورة وصلت إلى 100 منتج',
    );
  });

  test('removing a line leaves the others and does not call the server', () {
    final WorkingInvoice invoice = _right(
      _right(
        const WorkingInvoice.empty().addProduct(_product()),
      ).addProduct(_product(id: 2, category: ProductCategory.accessory)),
    );
    final WorkingInvoice remaining = invoice.removeProduct(1);
    expect(remaining.lines.single.product.id, 2);
    expect(remaining.groups.single.category, ProductCategory.accessory);
  });
}

WorkingInvoice _right(Either<Failure, WorkingInvoice> result) {
  return result.fold(
    (Failure failure) => fail(failure.message),
    (invoice) => invoice,
  );
}

CatalogProduct _product({
  int id = 1,
  ProductCategory category = ProductCategory.nationalMedicine,
  ProductAvailability availability = ProductAvailability.available,
  InvoiceCurrency currency = InvoiceCurrency.syp,
  String pharmacyUnitPrice = '15000.00',
  int minimumOrderQuantity = 1,
  int maximumOrderQuantity = 20,
  int availableQuantity = 16,
  bool offer = false,
  DateTime? offerEndsAt,
}) {
  return CatalogProduct(
    id: id,
    name: 'باراسيتامول 500',
    barcode: '6281000000001',
    manufacturerName: 'ابن الهيثم',
    activeIngredient: 'Paracetamol',
    imageUrl: null,
    category: category,
    availability: availability,
    status: ProductStatus.active,
    invoiceCurrency: currency,
    pharmacyUnitPrice: pharmacyUnitPrice,
    consumerUnitPrice: '20000.00',
    minimumOrderQuantity: minimumOrderQuantity,
    maximumOrderQuantity: maximumOrderQuantity,
    availableQuantity: availableQuantity,
    limitedQuantity: true,
    offerActive: offer,
    offerPaidUnits: offer ? 4 : null,
    offerFreeUnits: offer ? 1 : null,
    offerStartsAt: offer ? DateTime.utc(2026, 11, 1) : null,
    offerEndsAt: offer ? (offerEndsAt ?? DateTime.utc(2026, 11, 30)) : null,
  );
}
