import 'package:pharmacy/domain/entities/notifications/app_notification.dart';

/// Inbox list, or the statement opened from a payment notice.
class NotificationsState {
  const NotificationsState({
    this.items = const [],
    this.total = 0,
    this.unreadCount = 0,
    this.isLoading = false,
    this.error,
  });

  final List<AppNotification> items;
  final int total;
  final int unreadCount;
  final bool isLoading;
  final String? error;

  bool get hasMore => items.length < total;

  NotificationsState copyWith({
    List<AppNotification>? items,
    int? total,
    int? unreadCount,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) {
    return NotificationsState(
      items: items ?? this.items,
      total: total ?? this.total,
      unreadCount: unreadCount ?? this.unreadCount,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : error ?? this.error,
    );
  }
}

/// Where an inbox row should take the pharmacy.
class InvoiceTarget {
  const InvoiceTarget({required this.orderId, required this.invoiceId});

  final int orderId;
  final int invoiceId;
}
