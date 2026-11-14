import 'package:delivery/domain/entities/tasks/assigned_invoice.dart';

/// One assigned invoice, in the shape returned by `GET /driver/deliveries`.
class DeliveryTask {
  const DeliveryTask({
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
  final AssignedInvoice invoice;
}
