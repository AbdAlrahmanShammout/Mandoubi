import 'dart:async';

/// Loads order history and opens one invoice inside an order.
sealed class OrdersEvent {
  const OrdersEvent();
}

/// Loads the order list and the first most-requested page.
final class OrdersStarted extends OrdersEvent {
  const OrdersStarted();
}

/// Reloads history. [done] completes when the request finishes.
final class OrdersRefreshRequested extends OrdersEvent {
  const OrdersRefreshRequested(this.done);

  final Completer<void> done;
}

/// Opens one order. The lines stay read-only.
final class OrderOpened extends OrdersEvent {
  const OrderOpened(this.id);

  final int id;
}

/// Opens one category invoice already loaded on the current order.
final class InvoiceOpened extends OrdersEvent {
  const InvoiceOpened(this.id);

  final int id;
}

/// Loads an order and opens one of its invoices. Used from a notification.
final class OrdersInvoiceTargeted extends OrdersEvent {
  const OrdersInvoiceTargeted({required this.orderId, required this.invoiceId});

  final int orderId;
  final int invoiceId;
}

/// Returns from an invoice to its order, or from an order to the list.
final class OrdersStepBack extends OrdersEvent {
  const OrdersStepBack();
}
