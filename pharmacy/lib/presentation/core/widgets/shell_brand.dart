import 'package:flutter/material.dart';
import 'package:pharmacy/core/theme/app_colors.dart';
import 'package:pharmacy/core/theme/app_spacing.dart';
import 'package:pharmacy/core/theme/app_type_scale.dart';

/// Wordmark shown on the pharmacy shell and the sign-in screen.
class ShellBrand extends StatelessWidget {
  const ShellBrand({
    this.onDark = false,
    this.caption,
    this.markOnly = false,
    super.key,
  });

  final bool onDark;
  final String? caption;
  final bool markOnly;

  @override
  Widget build(BuildContext context) {
    final Color titleColor = onDark ? Colors.white : AppColors.textPrimary;
    final Color captionColor = onDark
        ? const Color(0xFFD5E4DC)
        : AppColors.textSecondary;
    final Widget mark = Container(
      width: AppSpacing.brandMark,
      height: AppSpacing.brandMark,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.primaryDark,
        borderRadius: BorderRadius.circular(11),
        boxShadow: const [
          BoxShadow(
            color: Color(0x24092D22),
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Image.asset('assets/brand/mandoubi_logo.png', fit: BoxFit.contain),
    );
    if (markOnly) {
      return mark;
    }
    return Row(
      children: [
        mark,
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'مندوبي',
              style: AppTypeScale.wordmarkStyle.copyWith(color: titleColor),
            ),
            if (caption != null)
              Text(
                caption!,
                style: AppTypeScale.captionStyle.copyWith(color: captionColor),
              ),
          ],
        ),
      ],
    );
  }
}
