import 'package:delivery/domain/entities/delivery/delivery_result.dart';
import 'package:delivery/domain/entities/delivery/non_delivery_reason.dart';

/// Arabic words for a delivery result.
abstract final class DeliveryLabels {
  static String result(DeliveryResult result) {
    return switch (result) {
      DeliveryResult.deliveredPaid => 'تم التسليم والدفع',
      DeliveryResult.deliveredUnpaid => 'تم التسليم دون دفع',
      DeliveryResult.notDelivered => 'لم يُسلَّم',
    };
  }

  static String reason(NonDeliveryReason reason) {
    return switch (reason) {
      NonDeliveryReason.pharmacyClosed => 'الصيدلية مغلقة',
      NonDeliveryReason.paymentUnavailable => 'لا يتوفر مبلغ الدفع',
    };
  }

  /// Local clock time of the event the server stored.
  static String time(DateTime occurredAt) {
    final DateTime local = occurredAt.toLocal();
    final String month = _two(local.month);
    final String day = _two(local.day);
    final String hour = _two(local.hour);
    final String minute = _two(local.minute);
    return '${local.year}-$month-$day $hour:$minute';
  }

  static String _two(int value) => value.toString().padLeft(2, '0');
}
