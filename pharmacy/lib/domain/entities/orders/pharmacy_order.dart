import 'package:pharmacy/domain/entities/invoice/invoice_money_total.dart';
import 'package:pharmacy/domain/entities/orders/pharmacy_invoice.dart';

/// A submitted order and the category invoices created from it.
class PharmacyOrder {
  const PharmacyOrder({
    required this.id,
    required this.pharmacyId,
    required this.pharmacyName,
    required this.status,
    required this.invoiceCount,
    required this.totals,
    required this.invoices,
    required this.createdAt,
  });

  final int id;
  final int pharmacyId;
  final String pharmacyName;
  final String status;
  final int invoiceCount;
  final List<InvoiceMoneyTotal> totals;
  final List<PharmacyInvoice> invoices;
  final DateTime createdAt;

  PharmacyInvoice? invoiceById(int id) {
    for (final PharmacyInvoice invoice in invoices) {
      if (invoice.id == id) {
        return invoice;
      }
    }
    return null;
  }
}
