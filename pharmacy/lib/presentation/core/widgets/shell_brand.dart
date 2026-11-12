import 'package:flutter/material.dart';
import 'package:pharmacy/core/theme/app_colors.dart';
import 'package:pharmacy/core/theme/app_spacing.dart';
import 'package:pharmacy/core/theme/app_type_scale.dart';

/// Wordmark shown on the pharmacy shell.
class ShellBrand extends StatelessWidget {
  const ShellBrand({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: AppSpacing.brandMark,
          height: AppSpacing.brandMark,
          alignment: Alignment.center,
          color: AppColors.primaryDark,
          child: Text(
            'م',
            style: AppTypeScale.wordmarkStyle.copyWith(color: Colors.white),
          ),
        ),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('مندوبي', style: AppTypeScale.wordmarkStyle),
            Text(
              'تطبيق الصيدلية',
              style: AppTypeScale.captionStyle.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
