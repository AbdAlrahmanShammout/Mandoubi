import 'package:pharmacy/domain/entities/catalog/catalog_product.dart';

/// Changes to the device invoice and the submit request.
sealed class InvoiceEvent {
  const InvoiceEvent();
}

/// Loads the invoice saved for the signed-in pharmacy.
final class InvoiceStarted extends InvoiceEvent {
  const InvoiceStarted(this.pharmacyId);

  final int pharmacyId;
}

/// Adds a product, or raises the paid quantity when the line already exists.
final class InvoiceLineAdded extends InvoiceEvent {
  const InvoiceLineAdded(this.product);

  final CatalogProduct product;
}

/// Puts the product on the invoice at an exact paid quantity.
final class InvoiceQuantityChosen extends InvoiceEvent {
  const InvoiceQuantityChosen({required this.product, required this.quantity});

  final CatalogProduct product;
  final int quantity;
}

/// Sets the paid quantity. The use case stops at the minimum and maximum.
final class InvoiceQuantityChanged extends InvoiceEvent {
  const InvoiceQuantityChanged({
    required this.productId,
    required this.paidQuantity,
  });

  final int productId;
  final int paidQuantity;
}

/// Removes one line from the device. This does not cancel a sent order.
final class InvoiceLineRemoved extends InvoiceEvent {
  const InvoiceLineRemoved(this.productId);

  final int productId;
}

/// Opens the confirmation step. Nothing is sent yet.
final class InvoiceReviewOpened extends InvoiceEvent {
  const InvoiceReviewOpened();
}

/// Returns from confirmation to the editable invoice.
final class InvoiceReviewClosed extends InvoiceEvent {
  const InvoiceReviewClosed();
}

/// Posts the invoice once. A second event while sending is ignored.
final class InvoiceSubmitRequested extends InvoiceEvent {
  const InvoiceSubmitRequested();
}

/// Drops a transient notice after it has been shown.
final class InvoiceNoticeConsumed extends InvoiceEvent {
  const InvoiceNoticeConsumed();
}

/// Starts another invoice after the created order has been shown.
final class InvoiceReset extends InvoiceEvent {
  const InvoiceReset();
}
