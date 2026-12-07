import 'package:pharmacy/domain/entities/notifications/app_notification.dart';

/// One server page of the pharmacy inbox.
class NotificationPage {
  const NotificationPage({
    required this.items,
    required this.total,
    required this.limit,
    required this.offset,
  });

  final List<AppNotification> items;
  final int total;
  final int limit;
  final int offset;

  bool get hasMore => offset + items.length < total;
}
