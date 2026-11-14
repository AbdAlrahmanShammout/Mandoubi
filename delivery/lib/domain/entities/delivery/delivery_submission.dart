import 'package:delivery/domain/entities/delivery/delivery_result.dart';
import 'package:delivery/domain/entities/delivery/non_delivery_reason.dart';

/// Fields the driver sends for one invoice. Time and driver come from the server.
class DeliverySubmission {
  const DeliverySubmission({
    required this.invoiceId,
    required this.result,
    this.recipientName,
    this.reason,
    this.note,
  });

  final int invoiceId;
  final DeliveryResult result;
  final String? recipientName;
  final NonDeliveryReason? reason;
  final String? note;
}
