import 'package:delivery/domain/entities/tasks/invoice_currency.dart';

/// One total kept in its own currency.
class MoneyTotal {
  const MoneyTotal({required this.currency, required this.amount});

  final InvoiceCurrency currency;
  final String amount;
}
