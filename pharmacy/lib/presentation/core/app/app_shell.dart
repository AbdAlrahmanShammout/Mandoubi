import 'package:flutter/material.dart';
import 'package:pharmacy/core/theme/app_colors.dart';
import 'package:pharmacy/core/theme/app_spacing.dart';
import 'package:pharmacy/core/theme/app_type_scale.dart';
import 'package:pharmacy/domain/entities/auth/pharmacy_profile.dart';
import 'package:pharmacy/presentation/core/widgets/shell_brand.dart';
import 'package:pharmacy/presentation/core/widgets/shell_destination.dart';
import 'package:pharmacy/presentation/features/catalog/pages/catalog_page.dart';

/// Signed-in frame: brand, notification entry, and five destinations.
class AppShell extends StatefulWidget {
  const AppShell({this.pharmacy, this.onSignOut, super.key});

  final PharmacyProfile? pharmacy;
  final VoidCallback? onSignOut;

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
            _ShellHeader(pharmacyName: widget.pharmacy?.name),
            Expanded(
              child: _ShellBody(
                destination: destination,
                pharmacy: widget.pharmacy,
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

class _ShellBody extends StatelessWidget {
  const _ShellBody({
    required this.destination,
    required this.pharmacy,
    required this.onSignOut,
  });

  final ShellDestination destination;
  final PharmacyProfile? pharmacy;
  final VoidCallback? onSignOut;

  @override
  Widget build(BuildContext context) {
    if (destination.label == 'المنتجات') {
      return const CatalogPage();
    }
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.page),
      child: Align(
        alignment: Alignment.topRight,
        child: destination.label == 'الحساب'
            ? _AccountPanel(
                pharmacy: pharmacy,
                description: destination.description,
                onSignOut: onSignOut,
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    destination.label,
                    key: const Key('shell-page-title'),
                    style: AppTypeScale.pageTitleStyle,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    destination.description,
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

class _ShellHeader extends StatelessWidget {
  const _ShellHeader({this.pharmacyName});

  final String? pharmacyName;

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
        children: [
          Expanded(child: ShellBrand(caption: pharmacyName)),
          IconButton(
            tooltip: 'الإشعارات',
            onPressed: () {},
            style: IconButton.styleFrom(
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              minimumSize: const Size.square(AppSpacing.iconButton),
              maximumSize: const Size.square(AppSpacing.iconButton),
              padding: EdgeInsets.zero,
              shape: const RoundedRectangleBorder(
                side: BorderSide(color: AppColors.border),
              ),
            ),
            icon: const Icon(Icons.notifications_none, size: AppSpacing.icon),
          ),
        ],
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
  const _AccountPanel({
    required this.description,
    this.pharmacy,
    this.onSignOut,
  });

  final PharmacyProfile? pharmacy;
  final String description;
  final VoidCallback? onSignOut;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'الحساب',
          key: Key('shell-page-title'),
          style: AppTypeScale.pageTitleStyle,
        ),
        const SizedBox(height: 8),
        Text(
          pharmacy?.name ?? description,
          style: AppTypeScale.bodyStyle.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        if (pharmacy != null) ...[
          const SizedBox(height: 4),
          Text(
            pharmacy!.mobileNumber,
            style: AppTypeScale.captionStyle.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
        if (onSignOut != null) ...[
          const SizedBox(height: 20),
          OutlinedButton(
            onPressed: onSignOut,
            child: const Text('تسجيل الخروج'),
          ),
        ],
      ],
    );
  }
}
