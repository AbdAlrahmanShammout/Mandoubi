import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pharmacy/core/di/injection.dart';
import 'package:pharmacy/core/theme/app_colors.dart';
import 'package:pharmacy/core/theme/app_spacing.dart';
import 'package:pharmacy/core/theme/app_type_scale.dart';
import 'package:pharmacy/domain/entities/notifications/app_notification.dart';
import 'package:pharmacy/domain/failure/failure.dart';
import 'package:pharmacy/domain/repositories/notification_repository.dart';
import 'package:pharmacy/presentation/features/notifications/bloc/notifications_bloc.dart';
import 'package:pharmacy/presentation/features/notifications/bloc/notifications_event.dart';
import 'package:pharmacy/presentation/features/notifications/bloc/notifications_state.dart';
import 'package:pharmacy/presentation/features/notifications/pages/statement_page.dart';

/// Pharmacy inbox. An invoice row returns to the orders tab. A payment row opens the statement.
class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<NotificationsBloc>(
      create: (_) =>
          getIt<NotificationsBloc>()..add(const NotificationsStarted()),
      child: const _NotificationsView(),
    );
  }
}

class _NotificationsView extends StatelessWidget {
  const _NotificationsView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('الإشعارات'),
        actions: [
          TextButton(
            onPressed: () => context.read<NotificationsBloc>().add(
              const NotificationsMarkAllRequested(),
            ),
            child: const Text('تعليم الكل'),
          ),
        ],
      ),
      body: BlocBuilder<NotificationsBloc, NotificationsState>(
        builder: (BuildContext context, NotificationsState state) {
          if (state.isLoading && state.items.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.page),
            children: [
              if (state.error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    state.error!,
                    style: AppTypeScale.bodyStyle.copyWith(
                      color: AppColors.danger,
                    ),
                  ),
                ),
              if (state.items.isEmpty)
                const Text(
                  'لا توجد إشعارات',
                  style: AppTypeScale.pageTitleStyle,
                ),
              for (final AppNotification item in state.items)
                _NotificationTile(
                  item: item,
                  onOpen: () => _open(context, item),
                ),
              if (state.hasMore)
                TextButton(
                  onPressed: state.isLoading
                      ? null
                      : () => context.read<NotificationsBloc>().add(
                          const NotificationsNextPageRequested(),
                        ),
                  child: const Text('المزيد'),
                ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _open(BuildContext context, AppNotification item) async {
    if (item.isUnread) {
      context.read<NotificationsBloc>().add(NotificationReadRequested(item.id));
    }
    final NotificationRepository repository = getIt<NotificationRepository>();
    if (item.resourceType == 'invoice') {
      final result = await repository.readInvoiceOrderId(item.resourceId);
      if (!context.mounted) {
        return;
      }
      result.fold(
        (Failure failure) => ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(failure.message))),
        (int orderId) => Navigator.of(context).pop(
          InvoiceTarget(orderId: orderId, invoiceId: item.resourceId),
        ),
      );
      return;
    }
    if (item.resourceType == 'payment') {
      await Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const StatementPage()));
    }
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.item, required this.onOpen});

  final AppNotification item;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: onOpen,
        title: Text(
          item.title,
          style: AppTypeScale.bodyStyle.copyWith(
            fontWeight: item.isUnread ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
        subtitle: Text(item.body),
        trailing: Text(_clock(item.createdAt), style: AppTypeScale.captionStyle),
      ),
    );
  }
}

String _clock(DateTime value) {
  final DateTime local = value.toLocal();
  final String month = local.month.toString().padLeft(2, '0');
  final String day = local.day.toString().padLeft(2, '0');
  final String hour = local.hour.toString().padLeft(2, '0');
  final String minute = local.minute.toString().padLeft(2, '0');
  return '$day-$month ${local.year} $hour:$minute';
}
