import 'package:flutter/material.dart';
import 'package:delivery/core/theme/app_colors.dart';
import 'package:delivery/core/theme/app_spacing.dart';
import 'package:delivery/core/theme/app_type_scale.dart';
import 'package:delivery/domain/entities/tasks/delivery_task.dart';
import 'package:delivery/domain/entities/tasks/pharmacy_stop.dart';
import 'package:delivery/presentation/core/widgets/delivery_surfaces.dart';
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
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            key: const Key('stop-back'),
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back, size: 18),
            label: const Text('المهام', style: AppTypeScale.labelStyle),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(AppSpacing.inset),
          decoration: DeliverySurfaces.darkPanel(accentEdge: true),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                stop.name,
                style: AppTypeScale.pageTitleStyle.copyWith(
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                stop.address,
                style: AppTypeScale.bodyStyle.copyWith(color: AppColors.mint),
              ),
              const SizedBox(height: 4),
              Text(
                stop.mobileNumber,
                style: AppTypeScale.bodyStyle.copyWith(color: Colors.white),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const Text('الفواتير', style: AppTypeScale.sectionTitleStyle),
        const SizedBox(height: 8),
        for (var index = 0; index < stop.tasks.length; index++) ...[
          InvoiceTaskRow(
            task: stop.tasks[index],
            onRecord: () => onRecord(stop.tasks[index]),
          ),
          if (index < stop.tasks.length - 1) const SizedBox(height: 10),
        ],
      ],
    );
  }
}
