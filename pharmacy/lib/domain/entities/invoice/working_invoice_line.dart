import 'package:pharmacy/domain/entities/catalog/catalog_product.dart';
import 'package:pharmacy/domain/entities/invoice/money_amount.dart';

/// One product on the device invoice. Free units are calculated, not stored.
class WorkingInvoiceLine {
  const WorkingInvoiceLine({required this.product, required this.paidQuantity});

  final CatalogProduct product;
  final int paidQuantity;

  /// Free units while the offer window contains [now]. Otherwise zero.
  int freeQuantityAt(DateTime now) {
    if (!product.isOfferInForceAt(now)) {
      return 0;
    }
    final int paidUnits = product.offerPaidUnits ?? 0;
    final int freeUnits = product.offerFreeUnits ?? 0;
    if (paidUnits <= 0 || freeUnits <= 0) {
      return 0;
    }
    return (paidQuantity ~/ paidUnits) * freeUnits;
  }

  /// Paid plus free. This is the quantity that must fit in stock.
  int totalQuantityAt(DateTime now) {
    return paidQuantity + freeQuantityAt(now);
  }

  /// Pharmacy unit price times paid quantity. Free units are not charged.
  String get lineAmount {
    return MoneyAmount.multiply(product.pharmacyUnitPrice, paidQuantity);
  }

  /// True when paid plus free is more than the primary warehouse can cover.
  bool exceedsStockAt(DateTime now) {
    return totalQuantityAt(now) > product.availableQuantity;
  }

  /// Returns the same line with a new paid quantity.
  WorkingInvoiceLine copyWith({int? paidQuantity}) {
    return WorkingInvoiceLine(
      product: product,
      paidQuantity: paidQuantity ?? this.paidQuantity,
    );
  }
}
