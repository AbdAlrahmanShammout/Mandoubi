import 'package:flutter/material.dart';
import 'package:delivery/core/theme/app_colors.dart';
import 'package:delivery/core/theme/app_spacing.dart';
import 'package:delivery/core/theme/app_type_scale.dart';
import 'package:delivery/domain/entities/auth/driver_profile.dart';
import 'package:delivery/presentation/core/widgets/shell_brand.dart';
import 'package:delivery/presentation/core/widgets/shell_destination.dart';
import 'package:delivery/presentation/features/auth/driver_labels.dart';
import 'package:delivery/presentation/features/delivery/delivery_result_route.dart';
import 'package:delivery/presentation/features/tasks/pages/tasks_page.dart';

/// Signed-in frame: brand and the driver destinations.
class AppShell extends StatefulWidget {
  const AppShell({
    required this.driver,
    this.onSignOut,
    this.openResult,
    super.key,
  });

  final DriverProfile driver;
  final VoidCallback? onSignOut;

  /// Set in tests. The running app opens the result page from [getIt].
  final DeliveryResultOpener? openResult;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final ShellDestination destination = ShellDestination.all[_selectedIndex];
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _ShellHeader(mobileNumber: widget.driver.mobileNumber),
            Expanded(
              child: destination.label == 'المهام'
                  ? TasksPage(openResult: widget.openResult)
                  : _AccountPanel(
                      driver: widget.driver,
                      onSignOut: widget.onSignOut,
                    ),
            ),
            _ShellNav(
              selectedIndex: _selectedIndex,
              onSelected: (int index) => setState(() => _selectedIndex = index),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShellHeader extends StatelessWidget {
  const _ShellHeader({required this.mobileNumber});

  final String mobileNumber;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: AppSpacing.headerHeight,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [Expanded(child: ShellBrand(caption: mobileNumber))],
      ),
    );
  }
}

class _ShellNav extends StatelessWidget {
  const _ShellNav({required this.selectedIndex, required this.onSelected});

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      child: SafeArea(
        top: false,
        child: Container(
          height: AppSpacing.navHeight,
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: Row(
            children: [
              for (var index = 0; index < ShellDestination.all.length; index++)
                Expanded(
                  child: _ShellNavButton(
                    destination: ShellDestination.all[index],
                    isSelected: index == selectedIndex,
                    onPressed: () => onSelected(index),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ShellNavButton extends StatelessWidget {
  const _ShellNavButton({
    required this.destination,
    required this.isSelected,
    required this.onPressed,
  });

  final ShellDestination destination;
  final bool isSelected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final Color color = isSelected
        ? AppColors.primary
        : AppColors.textSecondary;
    return InkWell(
      onTap: onPressed,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(destination.icon, size: AppSpacing.icon, color: color),
          const SizedBox(height: 2),
          Text(
            destination.label,
            style: AppTypeScale.navLabelStyle.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}

class _AccountPanel extends StatelessWidget {
  const _AccountPanel({required this.driver, this.onSignOut});

  final DriverProfile driver;
  final VoidCallback? onSignOut;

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
              'الحساب',
              key: Key('shell-page-title'),
              style: AppTypeScale.pageTitleStyle,
            ),
            const SizedBox(height: 8),
            Text(
              driver.mobileNumber,
              key: const Key('account-mobile'),
              style: AppTypeScale.bodyStyle,
            ),
            const SizedBox(height: 4),
            Text(
              'الحالة ${DriverLabels.status(driver.status)}',
              key: const Key('account-status'),
              style: AppTypeScale.captionStyle.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            if (onSignOut != null) ...[
              const SizedBox(height: 20),
              OutlinedButton(
                onPressed: onSignOut,
                child: const Text('تسجيل الخروج'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
