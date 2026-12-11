import 'package:flutter/material.dart';
import 'package:delivery/core/theme/app_colors.dart';
import 'package:delivery/core/theme/app_spacing.dart';
import 'package:delivery/core/theme/app_type_scale.dart';
import 'package:delivery/domain/entities/tasks/delivery_task.dart';
import 'package:delivery/domain/entities/tasks/money_total.dart';
import 'package:delivery/presentation/core/widgets/delivery_surfaces.dart';
import 'package:delivery/presentation/features/tasks/task_labels.dart';

/// One assigned invoice. The driver records a result and cannot reject it.
class InvoiceTaskRow extends StatelessWidget {
  const InvoiceTaskRow({required this.task, required this.onRecord, super.key});

  final DeliveryTask task;
  final VoidCallback onRecord;

  @override
  Widget build(BuildContext context) {
    final Color accent = DeliverySurfaces.accent(task.invoice.category);
    final Color soft = DeliverySurfaces.soft(task.invoice.category);
    final Color statusColor = DeliverySurfaces.statusColor(task.invoice.status);
    return Container(
      key: Key('task-invoice-${task.invoiceId}'),
      decoration: DeliverySurfaces.card(accent: accent),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.inset,
              vertical: 12,
            ),
            decoration: BoxDecoration(
              color: soft,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppSpacing.cardRadius),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  DeliverySurfaces.icon(task.invoice.category),
                  size: 18,
                  color: accent,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    TaskLabels.category(task.invoice.category),
                    style: AppTypeScale.bodyStyle.copyWith(
                      color: accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.inset),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'طلب ${task.orderId} · ${TaskLabels.status(task.invoice.status)}',
                  key: Key('task-status-${task.invoiceId}'),
                  style: AppTypeScale.captionStyle.copyWith(color: statusColor),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final MoneyTotal total in task.invoice.totals)
                      _MoneyChip(label: 'القيمة ${TaskLabels.money(total)}'),
                  ],
                ),
                const SizedBox(height: 8),
                if (task.invoice.hasAmountToCollect)
                  for (final MoneyTotal total in task.invoice.totals)
                    Text(
                      'للتحصيل ${TaskLabels.money(total)}',
                      key: Key(
                        'task-collect-${task.invoiceId}-${total.currency.apiValue}',
                      ),
                      style: AppTypeScale.bodyStyle.copyWith(
                        color: accent,
                        fontWeight: FontWeight.w700,
                      ),
                    )
                else
                  Text(
                    'لا يوجد مبلغ للتحصيل',
                    key: Key('task-collect-none-${task.invoiceId}'),
                    style: AppTypeScale.captionStyle.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    key: Key('record-result-${task.invoiceId}'),
                    onPressed: onRecord,
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('تسجيل النتيجة'),
                        SizedBox(width: 8),
                        Icon(Icons.arrow_forward, size: 18),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MoneyChip extends StatelessWidget {
  const _MoneyChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: AppTypeScale.captionStyle.copyWith(
          color: AppColors.primary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
