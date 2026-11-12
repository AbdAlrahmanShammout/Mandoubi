import 'package:pharmacy/domain/entities/catalog/catalog_enums.dart';

/// One total kept in its own currency.
class InvoiceMoneyTotal {
  const InvoiceMoneyTotal({required this.currency, required this.amount});

  final InvoiceCurrency currency;
  final String amount;
}
