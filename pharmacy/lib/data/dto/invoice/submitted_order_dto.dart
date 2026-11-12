import 'package:json_annotation/json_annotation.dart';
import 'package:pharmacy/domain/entities/catalog/catalog_enums.dart';
import 'package:pharmacy/domain/entities/invoice/invoice_money_total.dart';
import 'package:pharmacy/domain/entities/invoice/submitted_order.dart';

part 'submitted_order_dto.g.dart';

/// One currency total on an order or a category invoice.
@JsonSerializable()
class MoneyTotalDto {
  const MoneyTotalDto({required this.currency, required this.amount});

  final String currency;
  final String amount;

  factory MoneyTotalDto.fromJson(Map<String, dynamic> json) {
    return _$MoneyTotalDtoFromJson(json);
  }

  Map<String, dynamic> toJson() => _$MoneyTotalDtoToJson(this);

  InvoiceMoneyTotal toEntity() {
    return InvoiceMoneyTotal(currency: _currency(currency), amount: amount);
  }
}

/// A category invoice on the created order. Item snapshots are not required here.
@JsonSerializable()
class SubmittedInvoiceDto {
  const SubmittedInvoiceDto({
    required this.id,
    required this.orderId,
    required this.category,
    required this.status,
    required this.totals,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final int orderId;
  final String category;
  final String status;
  final List<MoneyTotalDto> totals;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory SubmittedInvoiceDto.fromJson(Map<String, dynamic> json) {
    return _$SubmittedInvoiceDtoFromJson(json);
  }

  Map<String, dynamic> toJson() => _$SubmittedInvoiceDtoToJson(this);

  SubmittedInvoice toEntity() {
    return SubmittedInvoice(
      id: id,
      category: _category(category),
      status: status,
      totals: [for (final MoneyTotalDto total in totals) total.toEntity()],
    );
  }
}

/// `OrderResponse` fields the success screen reads. Extra item fields are ignored.
@JsonSerializable()
class SubmittedOrderDto {
  const SubmittedOrderDto({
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
  final List<SubmittedInvoiceDto> invoices;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory SubmittedOrderDto.fromJson(Map<String, dynamic> json) {
    return _$SubmittedOrderDtoFromJson(json);
  }

  Map<String, dynamic> toJson() => _$SubmittedOrderDtoToJson(this);

  SubmittedOrder toEntity() {
    return SubmittedOrder(
      id: id,
      status: status,
      invoiceCount: invoiceCount,
      totals: [for (final MoneyTotalDto total in totals) total.toEntity()],
      invoices: [
        for (final SubmittedInvoiceDto invoice in invoices) invoice.toEntity(),
      ],
      createdAt: createdAt,
    );
  }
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
