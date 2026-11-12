import 'package:pharmacy/domain/entities/catalog/catalog_enums.dart';
import 'package:pharmacy/domain/entities/invoice/invoice_money_total.dart';

/// One category invoice returned after the order is created.
class SubmittedInvoice {
  const SubmittedInvoice({
    required this.id,
    required this.category,
    required this.status,
    required this.totals,
  });

  final int id;
  final ProductCategory category;
  final String status;
  final List<InvoiceMoneyTotal> totals;
}

/// The order created by submitting the working invoice. It is read-only.
class SubmittedOrder {
  const SubmittedOrder({
    required this.id,
    required this.status,
    required this.invoiceCount,
    required this.totals,
    required this.invoices,
    required this.createdAt,
  });

  final int id;
  final String status;
  final int invoiceCount;
  final List<InvoiceMoneyTotal> totals;
  final List<SubmittedInvoice> invoices;
  final DateTime createdAt;
}
