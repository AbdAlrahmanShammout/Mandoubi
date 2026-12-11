import 'package:flutter/material.dart';
import 'package:delivery/core/theme/app_colors.dart';
import 'package:delivery/core/theme/app_spacing.dart';
import 'package:delivery/core/theme/app_type_scale.dart';
import 'package:delivery/domain/entities/delivery/delivery_result.dart';
import 'package:delivery/domain/entities/delivery/delivery_text_limits.dart';
import 'package:delivery/domain/entities/delivery/non_delivery_reason.dart';
import 'package:delivery/domain/entities/tasks/delivery_task.dart';
import 'package:delivery/domain/entities/tasks/money_total.dart';
import 'package:delivery/presentation/core/widgets/delivery_surfaces.dart';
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
    super.key,
  });

  final DeliveryTask task;
  final DeliveryState state;
  final TextEditingController recipientController;
  final TextEditingController noteController;
  final ValueChanged<DeliveryResult> onResult;
  final ValueChanged<NonDeliveryReason> onReason;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final Color accent = DeliverySurfaces.accent(task.invoice.category);
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.page),
      children: [
        Container(
          padding: const EdgeInsets.all(AppSpacing.inset),
          decoration: DeliverySurfaces.darkPanel(accentEdge: true),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                TaskLabels.category(task.invoice.category),
                style: AppTypeScale.labelStyle.copyWith(color: AppColors.mint),
              ),
              const SizedBox(height: 4),
              Text(
                'طلب ${task.orderId}',
                style: AppTypeScale.pageTitleStyle.copyWith(
                  color: Colors.white,
                ),
              ),
              if (task.invoice.hasAmountToCollect) ...[
                const SizedBox(height: 8),
                for (final MoneyTotal total in task.invoice.totals)
                  Text(
                    'للتحصيل ${TaskLabels.money(total)}',
                    style: AppTypeScale.bodyStyle.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        const Text('النتيجة', style: AppTypeScale.sectionTitleStyle),
        const SizedBox(height: 8),
        for (final DeliveryResult result in DeliveryResult.values) ...[
          _ChoiceButton(
            choiceKey: Key('result-${result.apiValue}'),
            label: DeliveryLabels.result(result),
            icon: _resultIcon(result),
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
              prefixIcon: Icon(Icons.person_outline, size: 18),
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
              icon: _reasonIcon(reason),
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
          Container(
            padding: const EdgeInsets.all(AppSpacing.inset),
            decoration: BoxDecoration(
              color: AppColors.dangerSoft,
              borderRadius: BorderRadius.circular(AppSpacing.controlRadius),
            ),
            child: Text(
              state.error!,
              key: const Key('delivery-error'),
              style: AppTypeScale.labelStyle.copyWith(color: AppColors.danger),
            ),
          ),
        ],
        const SizedBox(height: 16),
        FilledButton(
          key: const Key('delivery-submit'),
          onPressed: state.isSubmitting ? null : onSubmit,
          style: FilledButton.styleFrom(backgroundColor: accent),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(state.isSubmitting ? 'جارٍ التسجيل' : 'تسجيل النتيجة'),
              if (!state.isSubmitting) ...[
                const SizedBox(width: 8),
                const Icon(Icons.arrow_forward, size: 18),
              ],
            ],
          ),
        ),
      ],
    );
  }

  IconData _resultIcon(DeliveryResult result) {
    return switch (result) {
      DeliveryResult.deliveredPaid => Icons.payments_outlined,
      DeliveryResult.deliveredUnpaid => Icons.inventory_2_outlined,
      DeliveryResult.notDelivered => Icons.highlight_off_outlined,
    };
  }

  IconData _reasonIcon(NonDeliveryReason reason) {
    return switch (reason) {
      NonDeliveryReason.pharmacyClosed => Icons.storefront_outlined,
      NonDeliveryReason.paymentUnavailable => Icons.money_off_outlined,
    };
  }
}

class _ChoiceButton extends StatelessWidget {
  const _ChoiceButton({
    required this.choiceKey,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onPressed,
  });

  final Key choiceKey;
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final Color foreground = selected ? Colors.white : AppColors.primary;
    return Material(
      color: selected ? AppColors.primary : AppColors.surface,
      borderRadius: BorderRadius.circular(AppSpacing.controlRadius),
      child: InkWell(
        key: choiceKey,
        onTap: onPressed,
        borderRadius: BorderRadius.circular(AppSpacing.controlRadius),
        child: Container(
          constraints: const BoxConstraints(minHeight: AppSpacing.buttonHeight),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.inset),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSpacing.controlRadius),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
            ),
          ),
          child: Row(
            children: [
              Icon(icon, size: 18, color: foreground),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: AppTypeScale.buttonStyle.copyWith(color: foreground),
                ),
              ),
              if (selected)
                const Icon(Icons.check, size: 18, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }
}
