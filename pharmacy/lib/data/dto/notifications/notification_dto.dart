import 'package:pharmacy/domain/entities/notifications/app_notification.dart';
import 'package:pharmacy/domain/entities/notifications/notification_page.dart';
import 'package:pharmacy/domain/entities/notifications/statement_summary.dart';

/// JSON for `GET /pharmacy/notifications`.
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

/// JSON for `GET /pharmacy/statement`, limited to the balances the inbox opens.
class StatementSummaryDto {
  const StatementSummaryDto({
    required this.pharmacyName,
    required this.currencies,
    required this.unpaidInvoices,
  });

  final String pharmacyName;
  final List<CurrencyBalance> currencies;
  final List<UnpaidInvoiceSummary> unpaidInvoices;

  factory StatementSummaryDto.fromJson(Map<String, dynamic> json) {
    return StatementSummaryDto(
      pharmacyName: json['pharmacyName'] as String,
      currencies: [
        for (final Object? item in _list(json['currencies']))
          if (item is Map)
            CurrencyBalance(
              currency: item['currency'] as String,
              outstanding: item['outstanding'] as String,
            ),
      ],
      unpaidInvoices: [
        for (final Object? item in _list(json['unpaidInvoices']))
          if (item is Map)
            UnpaidInvoiceSummary(
              invoiceId: _int(item['invoiceId']),
              orderId: _int(item['orderId']),
              currency: item['currency'] as String,
              amount: item['amount'] as String,
            ),
      ],
    );
  }

  StatementSummary toEntity() {
    return StatementSummary(
      pharmacyName: pharmacyName,
      currencies: currencies,
      unpaidInvoices: unpaidInvoices,
    );
  }
}

AppNotification _notification(Map<dynamic, dynamic> json) {
  final Object? readAt = json['readAt'];
  return AppNotification(
    id: _int(json['id']),
    kind: json['kind'] as String,
    title: json['title'] as String,
    body: json['body'] as String,
    resourceType: json['resourceType'] as String,
    resourceId: _int(json['resourceId']),
    readAt: readAt is String ? DateTime.parse(readAt) : null,
    createdAt: DateTime.parse(json['createdAt'] as String),
  );
}

List<Object?> _list(Object? value) {
  if (value is List<Object?>) {
    return value;
  }
  if (value is List) {
    return value.cast<Object?>();
  }
  return const [];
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
