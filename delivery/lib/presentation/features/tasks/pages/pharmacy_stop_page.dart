import 'package:flutter/material.dart';
import 'package:delivery/core/theme/app_colors.dart';
import 'package:delivery/core/theme/app_spacing.dart';
import 'package:delivery/core/theme/app_type_scale.dart';
import 'package:delivery/domain/entities/tasks/delivery_task.dart';
import 'package:delivery/domain/entities/tasks/pharmacy_stop.dart';
import 'package:delivery/presentation/features/tasks/widgets/invoice_task_row.dart';

/// Invoices for one pharmacy. The driver does not reorder the visit.
class PharmacyStopPage extends StatelessWidget {
  const PharmacyStopPage({
    required this.stop,
    required this.onBack,
    required this.onRecord,
    super.key,
  });

  final PharmacyStop stop;
  final VoidCallback onBack;
  final ValueChanged<DeliveryTask> onRecord;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.page),
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            key: const Key('stop-back'),
            onPressed: onBack,
            icon: const Icon(Icons.arrow_forward, size: 18),
            label: const Text('المهام', style: AppTypeScale.labelStyle),
          ),
        ),
        const SizedBox(height: 8),
        Text(stop.name, style: AppTypeScale.pageTitleStyle),
        const SizedBox(height: 4),
        Text(
          stop.address,
          style: AppTypeScale.bodyStyle.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 2),
        Text(stop.mobileNumber, style: AppTypeScale.bodyStyle),
        const SizedBox(height: 12),
        for (final task in stop.tasks)
          InvoiceTaskRow(task: task, onRecord: () => onRecord(task)),
      ],
    );
  }
}
