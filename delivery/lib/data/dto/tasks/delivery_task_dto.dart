import 'package:json_annotation/json_annotation.dart';
import 'package:delivery/domain/entities/tasks/assigned_invoice.dart';
import 'package:delivery/domain/entities/tasks/delivery_task.dart';
import 'package:delivery/domain/entities/tasks/invoice_currency.dart';
import 'package:delivery/domain/entities/tasks/money_total.dart';
import 'package:delivery/domain/entities/tasks/product_category.dart';

part 'delivery_task_dto.g.dart';

/// One currency total on an assigned invoice.
@JsonSerializable()
class MoneyTotalDto {
  const MoneyTotalDto({required this.currency, required this.amount});

  final String currency;
  final String amount;

  factory MoneyTotalDto.fromJson(Map<String, dynamic> json) {
    return _$MoneyTotalDtoFromJson(json);
  }

  Map<String, dynamic> toJson() => _$MoneyTotalDtoToJson(this);

  MoneyTotal toEntity() {
    final InvoiceCurrency? parsed = InvoiceCurrency.fromApi(currency);
    if (parsed == null) {
      throw FormatException('Unknown currency $currency');
    }
    return MoneyTotal(currency: parsed, amount: amount);
  }
}

/// Invoice fields the driver list keeps. Item snapshots are ignored.
@JsonSerializable(explicitToJson: true)
class AssignedInvoiceDto {
  const AssignedInvoiceDto({
    required this.id,
    required this.orderId,
    required this.category,
    required this.status,
    required this.totals,
  });

  final int id;
  final int orderId;
  final String category;
  final String status;
  final List<MoneyTotalDto> totals;

  factory AssignedInvoiceDto.fromJson(Map<String, dynamic> json) {
    return _$AssignedInvoiceDtoFromJson(json);
  }

  Map<String, dynamic> toJson() => _$AssignedInvoiceDtoToJson(this);

  AssignedInvoice toEntity() {
    final ProductCategory? parsed = ProductCategory.fromApi(category);
    if (parsed == null) {
      throw FormatException('Unknown category $category');
    }
    return AssignedInvoice(
      id: id,
      orderId: orderId,
      category: parsed,
      status: status,
      totals: [for (final MoneyTotalDto total in totals) total.toEntity()],
    );
  }
}

/// `GET /driver/deliveries` row.
@JsonSerializable(explicitToJson: true)
class DeliveryTaskDto {
  const DeliveryTaskDto({
    required this.id,
    required this.invoiceId,
    required this.orderId,
    required this.driverId,
    required this.pharmacyName,
    required this.pharmacyMobile,
    required this.pharmacyAddress,
    required this.invoice,
  });

  final int id;
  final int invoiceId;
  final int orderId;
  final int driverId;
  final String pharmacyName;
  final String pharmacyMobile;
  final String pharmacyAddress;
  final AssignedInvoiceDto invoice;

  factory DeliveryTaskDto.fromJson(Map<String, dynamic> json) {
    return _$DeliveryTaskDtoFromJson(json);
  }

  Map<String, dynamic> toJson() => _$DeliveryTaskDtoToJson(this);

  DeliveryTask toEntity() {
    return DeliveryTask(
      id: id,
      invoiceId: invoiceId,
      orderId: orderId,
      driverId: driverId,
      pharmacyName: pharmacyName,
      pharmacyMobile: pharmacyMobile,
      pharmacyAddress: pharmacyAddress,
      invoice: invoice.toEntity(),
    );
  }
}
