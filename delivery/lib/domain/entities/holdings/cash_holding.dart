import 'package:delivery/domain/entities/tasks/invoice_currency.dart';

/// Cash one driver collected in a single currency and has not yet handed over.
class CashHolding {
  const CashHolding({
    required this.currency,
    required this.collected,
    required this.handedOver,
    required this.held,
  });

  final InvoiceCurrency currency;
  final String collected;
  final String handedOver;
  final String held;
}
