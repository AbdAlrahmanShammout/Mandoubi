/// One in-app message for the signed-in driver.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.resourceType,
    required this.resourceId,
    required this.readAt,
    required this.createdAt,
  });

  final int id;
  final String title;
  final String body;
  final String resourceType;
  final int resourceId;
  final DateTime? readAt;
  final DateTime createdAt;

  bool get isUnread => readAt == null;
}
