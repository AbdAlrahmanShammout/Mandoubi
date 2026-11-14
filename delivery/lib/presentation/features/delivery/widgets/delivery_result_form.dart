import 'package:flutter/material.dart';
import 'package:delivery/core/theme/app_colors.dart';
import 'package:delivery/core/theme/app_spacing.dart';
import 'package:delivery/core/theme/app_type_scale.dart';
import 'package:delivery/domain/entities/delivery/delivery_result.dart';
import 'package:delivery/domain/entities/delivery/delivery_text_limits.dart';
import 'package:delivery/domain/entities/delivery/non_delivery_reason.dart';
import 'package:delivery/domain/entities/tasks/delivery_task.dart';
import 'package:delivery/domain/entities/tasks/money_total.dart';
import 'package:delivery/presentation/features/delivery/bloc/delivery_state.dart';
import 'package:delivery/presentation/features/delivery/delivery_labels.dart';
import 'package:delivery/presentation/features/tasks/task_labels.dart';

/// The three results, the recipient or the reason, and one submit button.
class DeliveryResultForm extends StatelessWidget {
  const DeliveryResultForm({
    required this.task,
    required this.state,
    required this.recipientController,
    required this.noteController,
    required this.onResult,
    required this.onReason,
    required this.onSubmit,
    required this.onBack,
    super.key,
  });

  final DeliveryTask task;
  final DeliveryState state;
  final TextEditingController recipientController;
  final TextEditingController noteController;
  final ValueChanged<DeliveryResult> onResult;
  final ValueChanged<NonDeliveryReason> onReason;
  final VoidCallback onSubmit;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.page),
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            key: const Key('delivery-back'),
            onPressed: state.isSubmitting ? null : onBack,
            icon: const Icon(Icons.arrow_forward, size: 18),
            label: const Text('الزيارة', style: AppTypeScale.labelStyle),
          ),
        ),
        const SizedBox(height: 8),
        const Text('تسجيل النتيجة', style: AppTypeScale.pageTitleStyle),
        const SizedBox(height: 4),
        Text(
          '${TaskLabels.category(task.invoice.category)} · طلب ${task.orderId}',
          style: AppTypeScale.bodyStyle,
        ),
        if (task.invoice.hasAmountToCollect)
          for (final MoneyTotal total in task.invoice.totals)
            Text(
              'للتحصيل ${TaskLabels.money(total)}',
              style: AppTypeScale.bodyStyle.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
        const SizedBox(height: 16),
        for (final DeliveryResult result in DeliveryResult.values) ...[
          _ChoiceButton(
            choiceKey: Key('result-${result.apiValue}'),
            label: DeliveryLabels.result(result),
            selected: state.result == result,
            onPressed: state.isSubmitting ? null : () => onResult(result),
          ),
          const SizedBox(height: 8),
        ],
        if (state.needsRecipient) ...[
          const SizedBox(height: 8),
          const Text('اسم المستلم', style: AppTypeScale.labelStyle),
          const SizedBox(height: 6),
          TextField(
            key: const Key('delivery-recipient'),
            controller: recipientController,
            enabled: !state.isSubmitting,
            maxLength: DeliveryTextLimits.recipientNameMaxLength,
            style: AppTypeScale.fieldStyle,
            decoration: const InputDecoration(
              hintText: 'اسم من استلم البضاعة',
              counterText: '',
            ),
          ),
        ],
        if (state.needsReason) ...[
          const SizedBox(height: 8),
          const Text('سبب عدم التسليم', style: AppTypeScale.labelStyle),
          const SizedBox(height: 6),
          for (final NonDeliveryReason reason in NonDeliveryReason.values) ...[
            _ChoiceButton(
              choiceKey: Key('reason-${reason.apiValue}'),
              label: DeliveryLabels.reason(reason),
              selected: state.reason == reason,
              onPressed: state.isSubmitting ? null : () => onReason(reason),
            ),
            const SizedBox(height: 8),
          ],
        ],
        const SizedBox(height: 8),
        const Text('ملاحظة', style: AppTypeScale.labelStyle),
        const SizedBox(height: 6),
        TextField(
          key: const Key('delivery-note'),
          controller: noteController,
          enabled: !state.isSubmitting,
          maxLength: DeliveryTextLimits.noteMaxLength,
          maxLines: 3,
          style: AppTypeScale.fieldStyle,
          decoration: const InputDecoration(
            hintText: 'اختياري',
            counterText: '',
          ),
        ),
        if (state.error != null) ...[
          const SizedBox(height: 8),
          Text(
            state.error!,
            key: const Key('delivery-error'),
            style: AppTypeScale.labelStyle.copyWith(color: AppColors.danger),
          ),
        ],
        const SizedBox(height: 16),
        FilledButton(
          key: const Key('delivery-submit'),
          onPressed: state.isSubmitting ? null : onSubmit,
          child: Text(state.isSubmitting ? 'جارٍ التسجيل' : 'تسجيل النتيجة'),
        ),
      ],
    );
  }
}

class _ChoiceButton extends StatelessWidget {
  const _ChoiceButton({
    required this.choiceKey,
    required this.label,
    required this.selected,
    required this.onPressed,
  });

  final Key choiceKey;
  final String label;
  final bool selected;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    if (selected) {
      return FilledButton(
        key: choiceKey,
        onPressed: onPressed,
        child: Text(label),
      );
    }
    return OutlinedButton(
      key: choiceKey,
      onPressed: onPressed,
      child: Text(label),
    );
  }
}
