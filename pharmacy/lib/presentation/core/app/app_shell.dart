import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pharmacy/core/theme/app_colors.dart';
import 'package:pharmacy/core/theme/app_spacing.dart';
import 'package:pharmacy/core/theme/app_type_scale.dart';
import 'package:pharmacy/domain/entities/auth/pharmacy_profile.dart';
import 'package:pharmacy/domain/entities/catalog/catalog_product.dart';
import 'package:pharmacy/domain/repositories/notification_repository.dart';
import 'package:pharmacy/presentation/core/widgets/pharmacy_surfaces.dart';
import 'package:pharmacy/presentation/core/widgets/shell_brand.dart';
import 'package:pharmacy/presentation/core/widgets/shell_destination.dart';
import 'package:pharmacy/presentation/features/catalog/bloc/catalog_bloc.dart';
import 'package:pharmacy/presentation/features/catalog/bloc/catalog_event.dart';
import 'package:pharmacy/presentation/features/catalog/pages/catalog_page.dart';
import 'package:pharmacy/presentation/features/home/pages/home_page.dart';
import 'package:pharmacy/presentation/features/invoice/bloc/invoice_bloc.dart';
import 'package:pharmacy/presentation/features/invoice/bloc/invoice_event.dart';
import 'package:pharmacy/presentation/features/invoice/bloc/invoice_state.dart';
import 'package:pharmacy/presentation/features/invoice/pages/invoice_page.dart';
import 'package:pharmacy/presentation/features/notifications/bloc/notifications_state.dart';
import 'package:pharmacy/presentation/features/notifications/pages/notifications_page.dart';
import 'package:pharmacy/presentation/features/notifications/pages/statement_page.dart';
import 'package:pharmacy/presentation/features/orders/bloc/orders_bloc.dart';
import 'package:pharmacy/presentation/features/orders/bloc/orders_event.dart';
import 'package:pharmacy/presentation/features/orders/pages/orders_page.dart';

/// Signed-in frame: brand, notification entry, and five destinations.
class AppShell extends StatefulWidget {
  const AppShell({
    this.pharmacy,
    this.onSignOut,
    this.invoiceLineCount = 0,
    this.notifications,
    super.key,
  });

  final PharmacyProfile? pharmacy;
  final VoidCallback? onSignOut;
  final int invoiceLineCount;
  final NotificationRepository? notifications;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selectedIndex = 0;
  int _unreadCount = 0;

  @override
  void initState() {
    super.initState();
    _refreshUnread();
  }

  Future<void> _refreshUnread() async {
    final NotificationRepository? repository = widget.notifications;
    if (repository == null) {
      return;
    }
    final result = await repository.countUnread();
    if (!mounted) {
      return;
    }
    result.fold((_) {}, (int count) => setState(() => _unreadCount = count));
  }

  Future<void> _openNotifications() async {
    if (widget.notifications == null) {
      return;
    }
    final OrdersBloc orders = context.read<OrdersBloc>();
    final InvoiceTarget? target = await Navigator.of(context).push<InvoiceTarget>(
      MaterialPageRoute<InvoiceTarget>(builder: (_) => const NotificationsPage()),
    );
    await _refreshUnread();
    if (!mounted || target == null) {
      return;
    }
    setState(() {
      _selectedIndex = ShellDestination.all.indexWhere(
        (ShellDestination item) => item.label == 'الطلبات',
      );
    });
    orders.add(
      OrdersInvoiceTargeted(orderId: target.orderId, invoiceId: target.invoiceId),
    );
  }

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
    final String? pharmacyName = widget.pharmacy?.name;
    final String title = destination.label == 'الرئيسية' && pharmacyName != null
        ? 'مرحباً، $pharmacyName'
        : destination.label;
    final String eyebrow = pharmacyName ?? destination.description;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _ShellHeader(
              title: title,
              eyebrow: eyebrow,
              unreadCount: _unreadCount,
              onOpenNotifications: widget.notifications == null
                  ? null
                  : _openNotifications,
            ),
            Expanded(
              child: _ShellBody(
                destination: destination,
                pharmacy: widget.pharmacy,
                onSignOut: widget.onSignOut,
                onOpenCatalog: () => _openDestination('المنتجات'),
                onOpenInvoice: () => _openDestination('الفاتورة'),
                onOpenOrders: () => _openDestination('الطلبات'),
                onOpenProduct: (int id) {
                  context.read<CatalogBloc>().add(CatalogProductOpened(id));
                  _openDestination('المنتجات');
                },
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

int _paidQuantity(InvoiceState state, int productId) {
  for (final line in state.invoice.lines) {
    if (line.product.id == productId) {
      return line.paidQuantity;
    }
  }
  return 0;
}

class _ShellBody extends StatelessWidget {
  const _ShellBody({
    required this.destination,
    required this.pharmacy,
    required this.onSignOut,
    required this.onOpenCatalog,
    required this.onOpenInvoice,
    required this.onOpenOrders,
    required this.onOpenProduct,
  });

  final ShellDestination destination;
  final PharmacyProfile? pharmacy;
  final VoidCallback? onSignOut;
  final VoidCallback onOpenCatalog;
  final VoidCallback onOpenInvoice;
  final VoidCallback onOpenOrders;
  final ValueChanged<int> onOpenProduct;

  @override
  Widget build(BuildContext context) {
    if (destination.label == 'الرئيسية') {
      return HomePage(
        onOpenInvoice: onOpenInvoice,
        onOpenOrders: onOpenOrders,
        onOpenProduct: onOpenProduct,
      );
    }
    if (destination.label == 'المنتجات') {
      return BlocBuilder<InvoiceBloc, InvoiceState>(
        builder: (BuildContext context, InvoiceState invoiceState) {
          return CatalogPage(
            quantityOf: (int productId) =>
                _paidQuantity(invoiceState, productId),
            onAdd: (CatalogProduct product) {
              context.read<InvoiceBloc>().add(InvoiceLineAdded(product));
            },
            onSetQuantity: (CatalogProduct product, int quantity) {
              context.read<InvoiceBloc>().add(
                InvoiceQuantityChosen(product: product, quantity: quantity),
              );
            },
            onRemove: (CatalogProduct product) {
              context.read<InvoiceBloc>().add(InvoiceLineRemoved(product.id));
            },
          );
        },
      );
    }
    if (destination.label == 'الفاتورة') {
      return InvoicePage(onOpenCatalog: onOpenCatalog);
    }
    if (destination.label == 'الطلبات') {
      return const OrdersPage();
    }
    if (destination.label == 'الحساب') {
      return _AccountPanel(pharmacy: pharmacy, onSignOut: onSignOut);
    }
    return const SizedBox.shrink();
  }
}

class _ShellHeader extends StatelessWidget {
  const _ShellHeader({
    required this.title,
    required this.eyebrow,
    this.unreadCount = 0,
    this.onOpenNotifications,
  });

  final String title;
  final String eyebrow;
  final int unreadCount;
  final VoidCallback? onOpenNotifications;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: AppSpacing.headerHeight,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
      decoration: const BoxDecoration(
        color: Color(0xC2FFFFFF),
        border: Border(bottom: BorderSide(color: Color(0x1210372A))),
      ),
      child: Row(
        children: [
          const ShellBrand(markOnly: true),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  key: const Key('shell-page-title'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypeScale.pageTitleStyle,
                ),
                Text(
                  eyebrow,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypeScale.captionStyle.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'الإشعارات',
            onPressed: onOpenNotifications ?? () {},
            style: IconButton.styleFrom(
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              minimumSize: const Size.square(AppSpacing.iconButton),
              maximumSize: const Size.square(AppSpacing.iconButton),
              padding: EdgeInsets.zero,
              backgroundColor: AppColors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppSpacing.controlRadius),
                side: const BorderSide(color: AppColors.border),
              ),
            ),
            icon: _BellIcon(unreadCount: unreadCount),
          ),
        ],
      ),
    );
  }
}

class _BellIcon extends StatelessWidget {
  const _BellIcon({required this.unreadCount});

  final int unreadCount;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 28,
      height: AppSpacing.icon,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          const Icon(Icons.notifications_none, size: AppSpacing.icon),
          if (unreadCount > 0)
            PositionedDirectional(
              top: -6,
              end: -2,
              child: Container(
                constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                padding: const EdgeInsets.symmetric(horizontal: 3),
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.all(Radius.circular(8)),
                ),
                child: Text(
                  unreadCount > 99 ? '99+' : '$unreadCount',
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
    final Color color = isSelected ? AppColors.primary : AppColors.navIdle;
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
            PositionedDirectional(
              top: -6,
              end: -2,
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
  const _AccountPanel({this.pharmacy, this.onSignOut});

  final PharmacyProfile? pharmacy;
  final VoidCallback? onSignOut;

  @override
  Widget build(BuildContext context) {
    final PharmacyProfile? profile = pharmacy;
    final String name = profile?.name ?? 'الحساب';
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.page),
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            vertical: 22,
            horizontal: AppSpacing.inset,
          ),
          decoration: PharmacySurfaces.card(),
          child: Column(
            children: [
              Container(
                width: 62,
                height: 62,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.primarySoft,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  name.isEmpty ? 'م' : name.substring(0, 1),
                  style: AppTypeScale.pageTitleStyle.copyWith(
                    color: AppColors.primary,
                    fontSize: 22,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(name, style: AppTypeScale.pageTitleStyle),
              if (profile != null) ...[
                const SizedBox(height: 6),
                _StatusPill(active: profile.isActive),
              ],
            ],
          ),
        ),
        if (profile != null) ...[
          const SizedBox(height: 10),
          _ProfileFacts(profile: profile),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const StatementPage()),
              );
            },
            icon: const Icon(Icons.arrow_forward, size: 18),
            iconAlignment: IconAlignment.end,
            label: const Text('فتح كشف الحساب'),
          ),
        ],
        if (onSignOut != null) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: onSignOut,
            icon: const Icon(Icons.close, size: 16),
            label: const Text('تسجيل الخروج'),
          ),
          const SizedBox(height: 10),
          Text(
            'تسجيل الخروج ينهي الجلسة على الخادم. لا توجد حقول تعديل.',
            style: AppTypeScale.captionStyle.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ],
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: active ? AppColors.primarySoft : AppColors.warningSoft,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        active ? 'فعّال' : 'متوقف',
        style: AppTypeScale.badgeStyle.copyWith(
          color: active ? AppColors.success : AppColors.warning,
        ),
      ),
    );
  }
}

class _ProfileFacts extends StatelessWidget {
  const _ProfileFacts({required this.profile});

  final PharmacyProfile profile;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: PharmacySurfaces.card(),
      child: Column(
        children: [
          _FactRow(label: 'معرّف الصيدلية', value: '${profile.id}'),
          _FactRow(label: 'رقم الموبايل', value: profile.mobileNumber),
          _FactRow(label: 'العنوان', value: profile.address, isLast: true),
        ],
      ),
    );
  }
}

class _FactRow extends StatelessWidget {
  const _FactRow({
    required this.label,
    required this.value,
    this.isLast = false,
  });

  final String label;
  final String value;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 50),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.inset),
      decoration: BoxDecoration(
        border: isLast
            ? null
            : const Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          Text(
            label,
            style: AppTypeScale.captionStyle.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: AppTypeScale.labelStyle,
            ),
          ),
        ],
      ),
    );
  }
}
