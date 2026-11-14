import 'package:delivery/domain/entities/delivery/delivery_result.dart';
import 'package:delivery/domain/entities/delivery/non_delivery_reason.dart';
import 'package:delivery/domain/entities/delivery/recorded_delivery.dart';

/// The result being chosen, or the event the server already stored.
class DeliveryState {
  const DeliveryState({
    this.result,
    this.reason,
    this.isSubmitting = false,
    this.error,
    this.recorded,
  });

  final DeliveryResult? result;
  final NonDeliveryReason? reason;
  final bool isSubmitting;
  final String? error;
  final RecordedDelivery? recorded;

  bool get needsRecipient {
    return result == DeliveryResult.deliveredPaid ||
        result == DeliveryResult.deliveredUnpaid;
  }

  bool get needsReason => result == DeliveryResult.notDelivered;

  DeliveryState copyWith({
    DeliveryResult? result,
    NonDeliveryReason? reason,
    bool? isSubmitting,
    String? error,
    RecordedDelivery? recorded,
    bool clearReason = false,
    bool clearError = false,
  }) {
    return DeliveryState(
      result: result ?? this.result,
      reason: clearReason ? null : reason ?? this.reason,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      error: clearError ? null : error ?? this.error,
      recorded: recorded ?? this.recorded,
    );
  }
}
