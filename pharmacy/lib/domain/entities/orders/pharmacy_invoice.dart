import 'package:pharmacy/domain/entities/catalog/catalog_enums.dart';
import 'package:pharmacy/domain/entities/invoice/invoice_money_total.dart';
import 'package:pharmacy/domain/entities/orders/pharmacy_invoice_item.dart';

/// One category invoice after submission. It cannot be edited or cancelled.
class PharmacyInvoice {
  const PharmacyInvoice({
    required this.id,
    required this.orderId,
    required this.category,
    required this.status,
    required this.rejectionReasonLabel,
    required this.customReason,
    required this.notes,
    required this.totals,
    required this.items,
    required this.createdAt,
  });

  final int id;
  final int orderId;
  final ProductCategory category;
  final String status;
  final String? rejectionReasonLabel;
  final String? customReason;
  final String? notes;
  final List<InvoiceMoneyTotal> totals;
  final List<PharmacyInvoiceItem> items;
  final DateTime createdAt;

  bool get hasRejectionNote {
    return _hasText(rejectionReasonLabel) || _hasText(customReason);
  }

  bool get hasAcceptanceNote {
    return status != 'PENDING' && status != 'REJECTED' && _hasText(notes);
  }

  static bool _hasText(String? value) {
    return value != null && value.trim().isNotEmpty;
  }
}
