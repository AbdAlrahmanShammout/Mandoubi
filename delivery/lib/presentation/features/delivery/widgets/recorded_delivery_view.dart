import 'package:flutter/material.dart';
import 'package:delivery/core/theme/app_spacing.dart';
import 'package:delivery/core/theme/app_type_scale.dart';
import 'package:delivery/domain/entities/delivery/non_delivery_reason.dart';
import 'package:delivery/domain/entities/delivery/recorded_delivery.dart';
import 'package:delivery/presentation/features/delivery/delivery_labels.dart';

/// Confirms the result, the receiver or the reason, the time, and the driver.
class RecordedDeliveryView extends StatelessWidget {
  const RecordedDeliveryView({
    required this.recorded,
    required this.onDone,
    super.key,
  });

  final RecordedDelivery recorded;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final String? recipientName = recorded.recipientName;
    final NonDeliveryReason? reason = recorded.reason;
    final String? note = recorded.note;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.page),
      children: [
        const Text(
          'تم تسجيل النتيجة',
          key: Key('delivery-recorded'),
          style: AppTypeScale.pageTitleStyle,
        ),
        const SizedBox(height: 12),
        Text(
          DeliveryLabels.result(recorded.result),
          style: AppTypeScale.bodyStyle.copyWith(fontWeight: FontWeight.w600),
        ),
        if (recipientName != null) ...[
          const SizedBox(height: 4),
          Text('المستلم $recipientName', style: AppTypeScale.bodyStyle),
        ],
        if (reason != null) ...[
          const SizedBox(height: 4),
          Text(DeliveryLabels.reason(reason), style: AppTypeScale.bodyStyle),
        ],
        const SizedBox(height: 4),
        Text(
          'وقت التسجيل ${DeliveryLabels.time(recorded.occurredAt)}',
          key: const Key('delivery-recorded-time'),
          style: AppTypeScale.bodyStyle,
        ),
        const SizedBox(height: 4),
        Text(
          'رقم السائق ${recorded.driverId}',
          key: const Key('delivery-recorded-driver'),
          style: AppTypeScale.bodyStyle,
        ),
        if (note != null) ...[
          const SizedBox(height: 4),
          Text(note, style: AppTypeScale.bodyStyle),
        ],
        const SizedBox(height: 16),
        FilledButton(
          key: const Key('delivery-done'),
          onPressed: onDone,
          child: const Text('تم'),
        ),
      ],
    );
  }
}
