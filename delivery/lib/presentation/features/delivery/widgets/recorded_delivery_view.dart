import 'package:flutter/material.dart';
import 'package:delivery/core/theme/app_colors.dart';
import 'package:delivery/core/theme/app_spacing.dart';
import 'package:delivery/core/theme/app_type_scale.dart';
import 'package:delivery/domain/entities/delivery/non_delivery_reason.dart';
import 'package:delivery/domain/entities/delivery/recorded_delivery.dart';
import 'package:delivery/presentation/core/widgets/delivery_surfaces.dart';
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
        Container(
          padding: const EdgeInsets.all(AppSpacing.inset),
          decoration: DeliverySurfaces.darkPanel(accentEdge: true),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.mint.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.check, color: AppColors.mint, size: 20),
              ),
              const SizedBox(height: 12),
              Text(
                'تم تسجيل النتيجة',
                key: const Key('delivery-recorded'),
                style: AppTypeScale.pageTitleStyle.copyWith(
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                DeliveryLabels.result(recorded.result),
                style: AppTypeScale.bodyStyle.copyWith(
                  color: AppColors.mint,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          decoration: DeliverySurfaces.card(),
          child: Column(
            children: [
              if (recipientName != null)
                _FactLine(
                  icon: Icons.person_outline,
                  text: 'المستلم $recipientName',
                ),
              if (reason != null)
                _FactLine(
                  icon: Icons.info_outline,
                  text: DeliveryLabels.reason(reason),
                ),
              _FactLine(
                icon: Icons.schedule,
                text: 'وقت التسجيل ${DeliveryLabels.time(recorded.occurredAt)}',
                lineKey: const Key('delivery-recorded-time'),
              ),
              _FactLine(
                icon: Icons.badge_outlined,
                text: 'رقم السائق ${recorded.driverId}',
                lineKey: const Key('delivery-recorded-driver'),
                isLast: note == null,
              ),
              if (note != null)
                _FactLine(icon: Icons.notes_outlined, text: note, isLast: true),
            ],
          ),
        ),
        const SizedBox(height: 16),
        FilledButton(
          key: const Key('delivery-done'),
          onPressed: onDone,
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('تم'),
              SizedBox(width: 8),
              Icon(Icons.arrow_forward, size: 18),
            ],
          ),
        ),
      ],
    );
  }
}

class _FactLine extends StatelessWidget {
  const _FactLine({
    required this.icon,
    required this.text,
    this.lineKey,
    this.isLast = false,
  });

  final IconData icon;
  final String text;
  final Key? lineKey;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 50),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.inset),
      decoration: BoxDecoration(
        border: isLast
            ? null
            : const Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.textSecondary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, key: lineKey, style: AppTypeScale.bodyStyle),
          ),
        ],
      ),
    );
  }
}
