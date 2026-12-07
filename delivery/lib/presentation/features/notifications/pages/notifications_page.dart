import 'package:flutter/material.dart';
import 'package:delivery/core/theme/app_colors.dart';
import 'package:delivery/core/theme/app_spacing.dart';
import 'package:delivery/core/theme/app_type_scale.dart';
import 'package:delivery/domain/entities/notifications/app_notification.dart';
import 'package:delivery/domain/entities/notifications/notification_page.dart';
import 'package:delivery/domain/failure/failure.dart';
import 'package:delivery/domain/repositories/notification_repository.dart';

/// Driver inbox. An assignment row returns the invoice id to the tasks tab.
class DriverNotificationsPage extends StatefulWidget {
  const DriverNotificationsPage({required this.repository, super.key});

  final NotificationRepository repository;

  @override
  State<DriverNotificationsPage> createState() => _DriverNotificationsPageState();
}

class _DriverNotificationsPageState extends State<DriverNotificationsPage> {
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
      limit: 20,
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
      appBar: AppBar(
        title: const Text('الإشعارات'),
        actions: [
          TextButton(onPressed: _markAll, child: const Text('تعليم الكل')),
        ],
      ),
      body: _isLoading && _items.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(AppSpacing.page),
              children: [
                if (_error != null)
                  Text(
                    _error!,
                    style: AppTypeScale.bodyStyle.copyWith(color: AppColors.danger),
                  ),
                if (_items.isEmpty)
                  const Text('لا توجد إشعارات', style: AppTypeScale.pageTitleStyle),
                for (final AppNotification item in _items)
                  Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      onTap: () => _open(item),
                      title: Text(
                        item.title,
                        style: AppTypeScale.bodyStyle.copyWith(
                          fontWeight: item.isUnread ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                      subtitle: Text(item.body),
                    ),
                  ),
                if (_items.length < _total)
                  TextButton(
                    onPressed: _isLoading ? null : () => _load(reset: false),
                    child: const Text('المزيد'),
                  ),
              ],
            ),
    );
  }
}
