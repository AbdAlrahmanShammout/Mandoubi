import 'package:flutter/material.dart';
import 'package:delivery/core/theme/app_colors.dart';
import 'package:delivery/core/theme/app_spacing.dart';
import 'package:delivery/core/theme/app_type_scale.dart';

/// Header for a page pushed over the shell. The back control returns to the tab.
class DeliveryPageHeader extends StatelessWidget {
  const DeliveryPageHeader({
    required this.title,
    this.subtitle,
    this.action,
    this.onBack,
    this.backKey,
    this.canPop = true,
    super.key,
  });

  final String title;
  final String? subtitle;
  final Widget? action;
  final VoidCallback? onBack;
  final Key? backKey;
  final bool canPop;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xC2FFFFFF),
        border: Border(bottom: BorderSide(color: Color(0x1210372A))),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            4,
            4,
            AppSpacing.page,
            8,
          ),
          child: Row(
            children: [
              IconButton(
                key: backKey,
                tooltip: 'رجوع',
                onPressed: canPop
                    ? (onBack ?? () => Navigator.maybePop(context))
                    : null,
                icon: const Icon(Icons.arrow_back, size: 20),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypeScale.pageTitleStyle,
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypeScale.captionStyle.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
              ?action,
            ],
          ),
        ),
      ),
    );
  }
}
