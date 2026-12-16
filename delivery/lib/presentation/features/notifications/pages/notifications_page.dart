import 'package:flutter/material.dart';
import 'package:delivery/core/theme/app_colors.dart';
import 'package:delivery/core/theme/app_spacing.dart';
import 'package:delivery/core/theme/app_type_scale.dart';
import 'package:delivery/domain/entities/notifications/app_notification.dart';
import 'package:delivery/domain/entities/notifications/notification_page.dart';
import 'package:delivery/domain/failure/failure.dart';
import 'package:delivery/domain/repositories/notification_repository.dart';
import 'package:delivery/presentation/core/widgets/delivery_page_header.dart';
import 'package:delivery/presentation/core/widgets/delivery_surfaces.dart';

/// Driver inbox. An assignment row returns the invoice id to the tasks tab.
class DriverNotificationsPage extends StatefulWidget {
  const DriverNotificationsPage({required this.repository, super.key});

  final NotificationRepository repository;

  @override
  State<DriverNotificationsPage> createState() =>
      _DriverNotificationsPageState();
}

class _DriverNotificationsPageState extends State<DriverNotificationsPage> {
  static const int _pageSize = 40;
  final List<AppNotification> _items = [];
  int _total = 0;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load(reset: true);
  }

  Future<void> _load({required bool reset}) async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    final result = await widget.repository.list(
      limit: _pageSize,
      offset: reset ? 0 : _items.length,
    );
    if (!mounted) {
      return;
    }
    result.fold(
      (Failure failure) => setState(() {
        _isLoading = false;
        _error = failure.message;
      }),
      (NotificationPage page) => setState(() {
        _isLoading = false;
        _total = page.total;
        if (reset) {
          _items
            ..clear()
            ..addAll(page.items);
        } else {
          _items.addAll(page.items);
        }
      }),
    );
  }

  Future<void> _open(AppNotification item) async {
    if (item.isUnread) {
      await widget.repository.markRead(item.id);
    }
    if (!mounted) {
      return;
    }
    if (item.resourceType == 'invoice') {
      Navigator.of(context).pop(item.resourceId);
    }
  }

  Future<void> _markAll() async {
    final result = await widget.repository.markAllRead();
    if (!mounted) {
      return;
    }
    result.fold(
      (Failure failure) => setState(() => _error = failure.message),
      (_) => _load(reset: true),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          DeliveryPageHeader(
            title: 'الإشعارات',
            subtitle: 'آخر رسائل المندوب',
            action: TextButton(
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: _markAll,
              child: const Text('تعليم الكل'),
            ),
          ),
          Expanded(
            child: _isLoading && _items.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : ListView(
                    padding: const EdgeInsets.all(AppSpacing.page),
                    children: [
                      if (_error != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            _error!,
                            style: AppTypeScale.bodyStyle.copyWith(
                              color: AppColors.danger,
                            ),
                          ),
                        ),
                      if (_items.isEmpty) const _EmptyNotice(),
                      for (final AppNotification item in _items) ...[
                        _NotificationTile(
                          item: item,
                          onOpen: () => _open(item),
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (_items.length < _total)
                        TextButton(
                          onPressed: _isLoading
                              ? null
                              : () => _load(reset: false),
                          child: const Text('المزيد'),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _EmptyNotice extends StatelessWidget {
  const _EmptyNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.inset),
      decoration: DeliverySurfaces.card(),
      child: const Text('لا توجد إشعارات', style: AppTypeScale.pageTitleStyle),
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
    final Color accent = item.resourceType == 'invoice'
        ? AppColors.national
        : AppColors.primary;
    final Color soft = item.resourceType == 'invoice'
        ? AppColors.nationalSoft
        : AppColors.primarySoft;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        child: Ink(
          decoration: DeliverySurfaces.card(accent: unread ? accent : null),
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
                    Icon(
                      item.resourceType == 'invoice'
                          ? Icons.receipt_long_outlined
                          : Icons.notifications_none,
                      size: 18,
                      color: accent,
                    ),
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
                          item.resourceType == 'invoice' ? 'فتح المهمة' : 'فتح',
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
