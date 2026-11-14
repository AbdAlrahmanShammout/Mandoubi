import 'package:delivery/domain/entities/delivery/delivery_result.dart';
import 'package:delivery/domain/entities/delivery/non_delivery_reason.dart';

/// Choices on the delivery result page.
sealed class DeliveryEvent {
  const DeliveryEvent();
}

/// Selects delivered-paid, delivered-unpaid, or not delivered.
final class DeliveryResultChosen extends DeliveryEvent {
  const DeliveryResultChosen(this.result);

  final DeliveryResult result;
}

/// Selects the required reason for a missed delivery.
final class DeliveryReasonChosen extends DeliveryEvent {
  const DeliveryReasonChosen(this.reason);

  final NonDeliveryReason reason;
}

/// Sends the current result once.
final class DeliverySubmitted extends DeliveryEvent {
  const DeliverySubmitted({
    required this.invoiceId,
    required this.recipientName,
    required this.note,
  });

  final int invoiceId;
  final String recipientName;
  final String note;
}
