import 'package:delivery/domain/entities/notifications/app_notification.dart';
import 'package:delivery/domain/entities/notifications/notification_page.dart';

/// JSON for `GET /driver/notifications`.
class NotificationPageDto {
  const NotificationPageDto({
    required this.items,
    required this.total,
    required this.limit,
    required this.offset,
  });

  final List<AppNotification> items;
  final int total;
  final int limit;
  final int offset;

  factory NotificationPageDto.fromJson(Map<String, dynamic> json) {
    final Object? rawItems = json['items'];
    if (rawItems is! List) {
      throw const FormatException('Notification page has no items');
    }
    return NotificationPageDto(
      items: [
        for (final Object? item in rawItems)
          if (item is Map) _notification(item),
      ],
      total: _int(json['total']),
      limit: _int(json['limit']),
      offset: _int(json['offset']),
    );
  }

  NotificationPage toEntity() {
    return NotificationPage(
      items: items,
      total: total,
      limit: limit,
      offset: offset,
    );
  }
}

AppNotification _notification(Map<dynamic, dynamic> json) {
  final Object? readAt = json['readAt'];
  return AppNotification(
    id: _int(json['id']),
    title: json['title'] as String,
    body: json['body'] as String,
    resourceType: json['resourceType'] as String,
    resourceId: _int(json['resourceId']),
    readAt: readAt is String ? DateTime.parse(readAt) : null,
    createdAt: DateTime.parse(json['createdAt'] as String),
  );
}

int _int(Object? value) {
  if (value is int) {
    return value;
  }
  if (value is num) {
    return value.toInt();
  }
  throw FormatException('Expected a number, received $value');
}
