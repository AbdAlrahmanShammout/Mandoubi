import 'package:delivery/domain/entities/tasks/money_total.dart';
import 'package:delivery/domain/entities/tasks/product_category.dart';

/// The invoice fields a driver needs on a stop. Line snapshots stay on the server.
class AssignedInvoice {
  const AssignedInvoice({
    required this.id,
    required this.orderId,
    required this.category,
    required this.status,
    required this.totals,
  });

  final int id;
  final int orderId;
  final ProductCategory category;
  final String status;
  final List<MoneyTotal> totals;

  /// The driver still has to collect this invoice.
  bool get hasAmountToCollect {
    return status == 'APPROVED' ||
        status == 'ASSIGNED' ||
        status == 'OUT_FOR_DELIVERY' ||
        status == 'DELIVERED_UNPAID';
  }
}
