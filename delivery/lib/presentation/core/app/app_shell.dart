import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:delivery/core/theme/app_colors.dart';
import 'package:delivery/core/theme/app_spacing.dart';
import 'package:delivery/core/theme/app_type_scale.dart';
import 'package:delivery/domain/entities/auth/driver_profile.dart';
import 'package:delivery/domain/repositories/holding_repository.dart';
import 'package:delivery/domain/repositories/notification_repository.dart';
import 'package:delivery/presentation/core/widgets/delivery_surfaces.dart';
import 'package:delivery/presentation/core/widgets/shell_brand.dart';
import 'package:delivery/presentation/core/widgets/shell_destination.dart';
import 'package:delivery/presentation/features/auth/driver_labels.dart';
import 'package:delivery/presentation/features/holdings/pages/holdings_page.dart';
import 'package:delivery/presentation/features/delivery/delivery_result_route.dart';
import 'package:delivery/presentation/features/notifications/pages/notifications_page.dart';
import 'package:delivery/presentation/features/tasks/bloc/tasks_bloc.dart';
import 'package:delivery/presentation/features/tasks/bloc/tasks_event.dart';
import 'package:delivery/presentation/features/tasks/pages/tasks_page.dart';

/// Signed-in frame: brand, notification entry, and the driver destinations.
class AppShell extends StatefulWidget {
  const AppShell({
    required this.driver,
    this.onSignOut,
    this.openResult,
    this.notifications,
    this.holdings,
    super.key,
  });

  final DriverProfile driver;
  final VoidCallback? onSignOut;

  /// Set in tests. The running app opens the result page from [getIt].
  final DeliveryResultOpener? openResult;
  final NotificationRepository? notifications;
  final HoldingRepository? holdings;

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
    final NotificationRepository? repository = widget.notifications;
    if (repository == null) {
      return;
    }
    final TasksBloc tasks = context.read<TasksBloc>();
    final int? invoiceId = await Navigator.of(context).push<int>(
      MaterialPageRoute<int>(
        builder: (_) => DriverNotificationsPage(repository: repository),
      ),
    );
    await _refreshUnread();
    if (!mounted || invoiceId == null) {
      return;
    }
    setState(() => _selectedIndex = 0);
    tasks.add(TaskInvoiceOpened(invoiceId));
  }

  Widget _shellBody(String label) {
    if (label == 'المهام') {
      return TasksPage(openResult: widget.openResult);
    }
    if (label == 'العهدة') {
      return HoldingsPage(repository: widget.holdings);
    }
    return _AccountPanel(driver: widget.driver, onSignOut: widget.onSignOut);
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
            _ShellHeader(
              title: destination.label,
              eyebrow: widget.driver.mobileNumber,
              unreadCount: _unreadCount,
              onOpenNotifications: widget.notifications == null
                  ? null
                  : _openNotifications,
            ),
            Expanded(child: _shellBody(destination.label)),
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
    final Color color = isSelected ? AppColors.primary : AppColors.navIdle;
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
    final String mobile = driver.mobileNumber;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.page),
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            vertical: 22,
            horizontal: AppSpacing.inset,
          ),
          decoration: DeliverySurfaces.card(),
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
                  'م',
                  style: AppTypeScale.pageTitleStyle.copyWith(
                    color: AppColors.primary,
                    fontSize: 22,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                mobile,
                key: const Key('account-mobile'),
                style: AppTypeScale.pageTitleStyle,
              ),
              const SizedBox(height: 6),
              _StatusPill(
                label: 'الحالة ${DriverLabels.status(driver.status)}',
                active: driver.isActive,
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        _ProfileFacts(driver: driver),
        if (onSignOut != null) ...[
          const SizedBox(height: 16),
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
  const _StatusPill({required this.label, required this.active});

  final String label;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('account-status'),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: active ? AppColors.primarySoft : AppColors.warningSoft,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: AppTypeScale.badgeStyle.copyWith(
          color: active ? AppColors.success : AppColors.warning,
        ),
      ),
    );
  }
}

class _ProfileFacts extends StatelessWidget {
  const _ProfileFacts({required this.driver});

  final DriverProfile driver;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: DeliverySurfaces.card(),
      child: Column(
        children: [
          _FactRow(label: 'معرّف السائق', value: '${driver.id}'),
          _FactRow(
            label: 'رقم الموبايل',
            value: driver.mobileNumber,
            isLast: true,
          ),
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
