import 'package:json_annotation/json_annotation.dart';
import 'package:pharmacy/data/dto/invoice/submitted_order_dto.dart';
import 'package:pharmacy/domain/entities/catalog/catalog_enums.dart';
import 'package:pharmacy/domain/entities/orders/pharmacy_invoice.dart';
import 'package:pharmacy/domain/entities/orders/pharmacy_invoice_item.dart';
import 'package:pharmacy/domain/entities/orders/pharmacy_order.dart';

part 'pharmacy_order_dto.g.dart';

/// Snapshotted line from `InvoiceItemResponse`.
@JsonSerializable()
class PharmacyInvoiceItemDto {
  const PharmacyInvoiceItemDto({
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
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final int productId;
  final String productName;
  final String barcode;
  final String saleUnit;
  final int paidQuantity;
  final int freeQuantity;
  final int totalQuantity;
  final String unitPrice;
  final String consumerUnitPrice;
  final String currency;
  final String lineAmount;
  final int primaryWarehouseId;
  final int? offerPaidUnits;
  final int? offerFreeUnits;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory PharmacyInvoiceItemDto.fromJson(Map<String, dynamic> json) {
    return _$PharmacyInvoiceItemDtoFromJson(json);
  }

  Map<String, dynamic> toJson() => _$PharmacyInvoiceItemDtoToJson(this);

  PharmacyInvoiceItem toEntity() {
    return PharmacyInvoiceItem(
      id: id,
      productId: productId,
      productName: productName,
      barcode: barcode,
      saleUnit: _saleUnit(saleUnit),
      paidQuantity: paidQuantity,
      freeQuantity: freeQuantity,
      totalQuantity: totalQuantity,
      unitPrice: unitPrice,
      consumerUnitPrice: consumerUnitPrice,
      currency: _currency(currency),
      lineAmount: lineAmount,
      primaryWarehouseId: primaryWarehouseId,
      offerPaidUnits: offerPaidUnits,
      offerFreeUnits: offerFreeUnits,
    );
  }
}

/// One category invoice, including the rejection note when the server stored one.
@JsonSerializable()
class PharmacyInvoiceDto {
  const PharmacyInvoiceDto({
    required this.id,
    required this.orderId,
    required this.category,
    required this.status,
    required this.rejectionReasonId,
    required this.rejectionReasonLabel,
    required this.customReason,
    required this.totals,
    required this.items,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final int orderId;
  final String category;
  final String status;
  final int? rejectionReasonId;
  final String? rejectionReasonLabel;
  final String? customReason;
  final List<MoneyTotalDto> totals;
  final List<PharmacyInvoiceItemDto> items;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory PharmacyInvoiceDto.fromJson(Map<String, dynamic> json) {
    return _$PharmacyInvoiceDtoFromJson(json);
  }

  Map<String, dynamic> toJson() => _$PharmacyInvoiceDtoToJson(this);

  PharmacyInvoice toEntity() {
    return PharmacyInvoice(
      id: id,
      orderId: orderId,
      category: _category(category),
      status: status,
      rejectionReasonLabel: rejectionReasonLabel,
      customReason: customReason,
      totals: [for (final MoneyTotalDto total in totals) total.toEntity()],
      items: [for (final PharmacyInvoiceItemDto item in items) item.toEntity()],
      createdAt: createdAt,
    );
  }
}

/// `OrderResponse` for the history list and the order detail.
@JsonSerializable()
class PharmacyOrderDto {
  const PharmacyOrderDto({
    required this.id,
    required this.pharmacyId,
    required this.pharmacyName,
    required this.status,
    required this.invoiceCount,
    required this.totals,
    required this.invoices,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final int pharmacyId;
  final String pharmacyName;
  final String status;
  final int invoiceCount;
  final List<MoneyTotalDto> totals;
  final List<PharmacyInvoiceDto> invoices;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory PharmacyOrderDto.fromJson(Map<String, dynamic> json) {
    return _$PharmacyOrderDtoFromJson(json);
  }

  Map<String, dynamic> toJson() => _$PharmacyOrderDtoToJson(this);

  PharmacyOrder toEntity() {
    return PharmacyOrder(
      id: id,
      pharmacyId: pharmacyId,
      pharmacyName: pharmacyName,
      status: status,
      invoiceCount: invoiceCount,
      totals: [for (final MoneyTotalDto total in totals) total.toEntity()],
      invoices: [
        for (final PharmacyInvoiceDto invoice in invoices) invoice.toEntity(),
      ],
      createdAt: createdAt,
    );
  }
}

SaleUnit _saleUnit(String raw) {
  final SaleUnit? unit = SaleUnit.fromApi(raw);
  if (unit == null) {
    throw FormatException('Unknown sale unit $raw');
  }
  return unit;
}

InvoiceCurrency _currency(String raw) {
  final InvoiceCurrency? currency = InvoiceCurrency.fromApi(raw);
  if (currency == null) {
    throw FormatException('Unknown currency $raw');
  }
  return currency;
}

ProductCategory _category(String raw) {
  final ProductCategory? category = ProductCategory.fromApi(raw);
  if (category == null) {
    throw FormatException('Unknown category $raw');
  }
  return category;
}
