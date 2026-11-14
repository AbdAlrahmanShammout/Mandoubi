import 'package:flutter/material.dart';
import 'package:delivery/core/theme/app_colors.dart';
import 'package:delivery/core/theme/app_type_scale.dart';
import 'package:delivery/domain/entities/tasks/delivery_task.dart';
import 'package:delivery/domain/entities/tasks/money_total.dart';
import 'package:delivery/presentation/features/tasks/task_labels.dart';

/// One assigned invoice. The driver records a result and cannot reject it.
class InvoiceTaskRow extends StatelessWidget {
  const InvoiceTaskRow({required this.task, required this.onRecord, super.key});

  final DeliveryTask task;
  final VoidCallback onRecord;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: Key('task-invoice-${task.invoiceId}'),
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            TaskLabels.category(task.invoice.category),
            style: AppTypeScale.bodyStyle.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 2),
          Text(
            'طلب ${task.orderId} · ${TaskLabels.status(task.invoice.status)}',
            key: Key('task-status-${task.invoiceId}'),
            style: AppTypeScale.captionStyle,
          ),
          for (final MoneyTotal total in task.invoice.totals)
            Text(
              'القيمة ${TaskLabels.money(total)}',
              style: AppTypeScale.bodyStyle,
            ),
          if (task.invoice.hasAmountToCollect)
            for (final MoneyTotal total in task.invoice.totals)
              Text(
                'للتحصيل ${TaskLabels.money(total)}',
                key: Key(
                  'task-collect-${task.invoiceId}-${total.currency.apiValue}',
                ),
                style: AppTypeScale.bodyStyle.copyWith(
                  fontWeight: FontWeight.w600,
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
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              key: Key('record-result-${task.invoiceId}'),
              onPressed: onRecord,
              child: const Text('تسجيل النتيجة'),
            ),
          ),
        ],
      ),
    );
  }
}
