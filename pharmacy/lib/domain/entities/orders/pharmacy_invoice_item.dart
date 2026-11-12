import 'package:pharmacy/domain/entities/catalog/catalog_enums.dart';

/// One snapshotted line on a submitted invoice. Later product edits do not change it.
class PharmacyInvoiceItem {
  const PharmacyInvoiceItem({
    required this.id,
    required this.productId,
    required this.productName,
    required this.barcode,
    required this.saleUnit,
    required this.paidQuantity,
    required this.freeQuantity,
    required this.totalQuantity,
    required this.unitPrice,
    required this.consumerUnitPrice,
    required this.currency,
    required this.lineAmount,
    required this.primaryWarehouseId,
    required this.offerPaidUnits,
    required this.offerFreeUnits,
  });

  final int id;
  final int productId;
  final String productName;
  final String barcode;
  final SaleUnit saleUnit;
  final int paidQuantity;
  final int freeQuantity;
  final int totalQuantity;
  final String unitPrice;
  final String consumerUnitPrice;
  final InvoiceCurrency currency;
  final String lineAmount;

  /// Stock was reserved here. The pharmacy did not choose it, so the layout omits it.
  final int primaryWarehouseId;
  final int? offerPaidUnits;
  final int? offerFreeUnits;
}
