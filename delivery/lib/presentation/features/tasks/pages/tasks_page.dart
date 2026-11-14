import 'package:flutter/material.dart';
import 'package:delivery/core/theme/app_colors.dart';
import 'package:delivery/core/theme/app_spacing.dart';
import 'package:delivery/core/theme/app_type_scale.dart';

/// Tasks tab before assigned stops are loaded. It does not invent a route.
class TasksPage extends StatelessWidget {
  const TasksPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.page),
      child: Align(
        alignment: Alignment.topRight,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'المهام',
              key: Key('shell-page-title'),
              style: AppTypeScale.pageTitleStyle,
            ),
            const SizedBox(height: 8),
            Text(
              'مهمات التسليم تظهر هنا.',
              key: const Key('tasks-empty'),
              style: AppTypeScale.bodyStyle.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
