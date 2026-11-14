import 'package:delivery/domain/entities/delivery/delivery_result.dart';
import 'package:delivery/domain/entities/delivery/non_delivery_reason.dart';

/// The result the server stored, including the driver and the time it recorded.
class RecordedDelivery {
  const RecordedDelivery({
    required this.id,
    required this.assignmentId,
    required this.invoiceId,
    required this.driverId,
    required this.result,
    required this.occurredAt,
    required this.invoiceStatus,
    this.reason,
    this.note,
    this.recipientName,
  });

  final int id;
  final int assignmentId;
  final int invoiceId;
  final int driverId;
  final DeliveryResult result;
  final NonDeliveryReason? reason;
  final String? note;
  final String? recipientName;
  final DateTime occurredAt;
  final String invoiceStatus;
}
