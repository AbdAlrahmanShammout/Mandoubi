import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pharmacy/core/theme/app_colors.dart';
import 'package:pharmacy/core/theme/app_spacing.dart';
import 'package:pharmacy/core/theme/app_type_scale.dart';
import 'package:pharmacy/domain/entities/auth/pharmacy_profile.dart';
import 'package:pharmacy/domain/entities/catalog/catalog_product.dart';
import 'package:pharmacy/presentation/core/widgets/shell_brand.dart';
import 'package:pharmacy/presentation/core/widgets/shell_destination.dart';
import 'package:pharmacy/presentation/features/catalog/pages/catalog_page.dart';
import 'package:pharmacy/presentation/features/home/pages/home_page.dart';
import 'package:pharmacy/presentation/features/invoice/bloc/invoice_bloc.dart';
import 'package:pharmacy/presentation/features/invoice/bloc/invoice_event.dart';
import 'package:pharmacy/presentation/features/invoice/pages/invoice_page.dart';
import 'package:pharmacy/presentation/features/orders/pages/orders_page.dart';

/// Signed-in frame: brand, notification entry, and five destinations.
class AppShell extends StatefulWidget {
  const AppShell({
    this.pharmacy,
    this.onSignOut,
    this.invoiceLineCount = 0,
    super.key,
  });

  final PharmacyProfile? pharmacy;
  final VoidCallback? onSignOut;
  final int invoiceLineCount;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selectedIndex = 0;

  void _openDestination(String label) {
    setState(() {
      _selectedIndex = ShellDestination.all.indexWhere(
        (ShellDestination item) => item.label == label,
      );
    });
  }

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
                onOpenCatalog: () => _openDestination('المنتجات'),
                onOpenInvoice: () => _openDestination('الفاتورة'),
                onOpenOrders: () => _openDestination('الطلبات'),
              ),
            ),
            _ShellNav(
              selectedIndex: _selectedIndex,
              invoiceLineCount: widget.invoiceLineCount,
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
    required this.onOpenCatalog,
    required this.onOpenInvoice,
    required this.onOpenOrders,
  });

  final ShellDestination destination;
  final PharmacyProfile? pharmacy;
  final VoidCallback? onSignOut;
  final VoidCallback onOpenCatalog;
  final VoidCallback onOpenInvoice;
  final VoidCallback onOpenOrders;

  @override
  Widget build(BuildContext context) {
    if (destination.label == 'الرئيسية') {
      return HomePage(onOpenInvoice: onOpenInvoice, onOpenOrders: onOpenOrders);
    }
    if (destination.label == 'المنتجات') {
      return CatalogPage(
        onAdd: (CatalogProduct product) {
          context.read<InvoiceBloc>().add(InvoiceLineAdded(product));
        },
      );
    }
    if (destination.label == 'الفاتورة') {
      return InvoicePage(onOpenCatalog: onOpenCatalog);
    }
    if (destination.label == 'الطلبات') {
      return const OrdersPage();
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
  const _ShellNav({
    required this.selectedIndex,
    required this.invoiceLineCount,
    required this.onSelected,
  });

  final int selectedIndex;
  final int invoiceLineCount;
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
                    badgeCount: ShellDestination.all[index].label == 'الفاتورة'
                        ? invoiceLineCount
                        : 0,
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
    required this.badgeCount,
    required this.onPressed,
  });

  final ShellDestination destination;
  final bool isSelected;
  final int badgeCount;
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
          _NavIcon(
            icon: destination.icon,
            color: color,
            badgeCount: badgeCount,
          ),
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

class _NavIcon extends StatelessWidget {
  const _NavIcon({
    required this.icon,
    required this.color,
    required this.badgeCount,
  });

  final IconData icon;
  final Color color;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 28,
      height: AppSpacing.icon,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Icon(icon, size: AppSpacing.icon, color: color),
          if (badgeCount > 0)
            Positioned(
              top: -6,
              left: -2,
              child: Container(
                key: const Key('invoice-count'),
                constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                padding: const EdgeInsets.symmetric(horizontal: 3),
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.all(Radius.circular(8)),
                ),
                child: Text(
                  badgeCount > 99 ? '99+' : '$badgeCount',
                  style: AppTypeScale.badgeStyle.copyWith(
                    color: Colors.white,
                    height: 1,
                  ),
                ),
              ),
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
