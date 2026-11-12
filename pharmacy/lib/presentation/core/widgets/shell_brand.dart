import 'package:flutter/material.dart';
import 'package:pharmacy/core/theme/app_colors.dart';
import 'package:pharmacy/core/theme/app_spacing.dart';
import 'package:pharmacy/core/theme/app_type_scale.dart';

/// Wordmark shown on the pharmacy shell and the sign-in screen.
class ShellBrand extends StatelessWidget {
  const ShellBrand({this.onDark = false, this.caption, super.key});

  final bool onDark;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final Color titleColor = onDark ? Colors.white : AppColors.textPrimary;
    final Color captionColor = onDark
        ? const Color(0xFFD5E4DC)
        : AppColors.textSecondary;
    return Row(
      children: [
        Container(
          width: AppSpacing.brandMark,
          height: AppSpacing.brandMark,
          alignment: Alignment.center,
          color: onDark ? AppColors.primary : AppColors.primaryDark,
          child: Text(
            'م',
            style: AppTypeScale.badgeStyle.copyWith(
              color: Colors.white,
              fontSize: 14,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'مندوبي',
              style: AppTypeScale.wordmarkStyle.copyWith(color: titleColor),
            ),
            Text(
              caption ?? 'تطبيق الصيدلية',
              style: AppTypeScale.captionStyle.copyWith(color: captionColor),
            ),
          ],
        ),
      ],
    );
  }
}
