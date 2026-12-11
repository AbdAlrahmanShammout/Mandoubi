import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pharmacy/core/di/injection.dart';
import 'package:pharmacy/core/theme/app_colors.dart';
import 'package:pharmacy/core/theme/app_spacing.dart';
import 'package:pharmacy/core/theme/app_type_scale.dart';
import 'package:pharmacy/domain/entities/notifications/app_notification.dart';
import 'package:pharmacy/domain/failure/failure.dart';
import 'package:pharmacy/domain/repositories/notification_repository.dart';
import 'package:pharmacy/presentation/core/widgets/pharmacy_page_header.dart';
import 'package:pharmacy/presentation/core/widgets/pharmacy_surfaces.dart';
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
      body: Column(
        children: [
          PharmacyPageHeader(
            title: 'الإشعارات',
            subtitle: 'آخر رسائل الصيدلية',
            action: TextButton(
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: () => context.read<NotificationsBloc>().add(
                const NotificationsMarkAllRequested(),
              ),
              child: const Text('تعليم الكل'),
            ),
          ),
          Expanded(
            child: BlocBuilder<NotificationsBloc, NotificationsState>(
              builder: (BuildContext context, NotificationsState state) {
                if (state.isLoading && state.items.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }
                return RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: () => _refresh(context),
                  child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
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
                      const _EmptyNotice(message: 'لا توجد إشعارات'),
                    for (final AppNotification item in state.items) ...[
                      _NotificationTile(
                        item: item,
                        onOpen: () => _open(context, item),
                      ),
                      const SizedBox(height: 12),
                    ],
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
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _refresh(BuildContext context) {
    final Completer<void> done = Completer<void>();
    context.read<NotificationsBloc>().add(NotificationsRefreshRequested(done));
    return done.future;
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
        (int orderId) => Navigator.of(
          context,
        ).pop(InvoiceTarget(orderId: orderId, invoiceId: item.resourceId)),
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

class _EmptyNotice extends StatelessWidget {
  const _EmptyNotice({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.inset),
      decoration: PharmacySurfaces.card(),
      child: Text(message, style: AppTypeScale.pageTitleStyle),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.item, required this.onOpen});

  final AppNotification item;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final bool unread = item.isUnread;
    final Color accent = _accent(item);
    final Color soft = _soft(item);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        child: Ink(
          decoration: PharmacySurfaces.card(accent: unread ? accent : null),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.inset,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: soft,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(AppSpacing.cardRadius),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(_icon(item), size: 18, color: accent),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypeScale.bodyStyle.copyWith(
                          color: accent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (unread) ...[
                      const SizedBox(width: 8),
                      const _UnreadMark(),
                    ],
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.inset),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.body,
                      style: AppTypeScale.bodyStyle.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            _clock(item.createdAt),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypeScale.captionStyle.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          item.resourceType == 'payment'
                              ? 'فتح كشف الحساب'
                              : 'فتح الفاتورة',
                          style: AppTypeScale.captionStyle.copyWith(
                            color: accent,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _accent(AppNotification item) {
    if (item.resourceType == 'payment') {
      return AppColors.warning;
    }
    if (item.resourceType == 'invoice') {
      return AppColors.national;
    }
    return AppColors.primary;
  }

  Color _soft(AppNotification item) {
    if (item.resourceType == 'payment') {
      return AppColors.warningSoft;
    }
    if (item.resourceType == 'invoice') {
      return AppColors.nationalSoft;
    }
    return AppColors.primarySoft;
  }

  IconData _icon(AppNotification item) {
    if (item.resourceType == 'payment') {
      return Icons.account_balance_wallet_outlined;
    }
    if (item.resourceType == 'invoice') {
      return Icons.receipt_long_outlined;
    }
    return Icons.notifications_none;
  }
}

class _UnreadMark extends StatelessWidget {
  const _UnreadMark();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 8,
      height: 8,
      decoration: const BoxDecoration(
        color: AppColors.primary,
        shape: BoxShape.circle,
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
