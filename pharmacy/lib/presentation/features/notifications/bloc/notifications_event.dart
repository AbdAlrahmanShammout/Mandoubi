import 'dart:async';

/// Loads the inbox and opens the record named by one row.
sealed class NotificationsEvent {
  const NotificationsEvent();
}

/// Loads the first page and the unread count.
final class NotificationsStarted extends NotificationsEvent {
  const NotificationsStarted();
}

/// Appends the next page.
final class NotificationsNextPageRequested extends NotificationsEvent {
  const NotificationsNextPageRequested();
}

/// Marks one row read.
final class NotificationReadRequested extends NotificationsEvent {
  const NotificationReadRequested(this.id);

  final int id;
}

/// Marks every unread row.
final class NotificationsMarkAllRequested extends NotificationsEvent {
  const NotificationsMarkAllRequested();
}

/// Reloads the first page without leaving the inbox.
final class NotificationsRefreshRequested extends NotificationsEvent {
  const NotificationsRefreshRequested(this.done);

  final Completer<void> done;
}
