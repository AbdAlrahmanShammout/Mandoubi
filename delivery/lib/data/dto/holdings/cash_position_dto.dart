import 'package:delivery/domain/entities/holdings/cash_holding.dart';
import 'package:delivery/domain/entities/holdings/cash_position.dart';
import 'package:delivery/domain/entities/tasks/invoice_currency.dart';

/// JSON for `GET /driver/settlement`.
class CashPositionDto {
  const CashPositionDto({required this.holdings});

  final List<CashHolding> holdings;

  factory CashPositionDto.fromJson(Map<String, dynamic> json) {
    final Object? rawHoldings = json['holdings'];
    if (rawHoldings is! List) {
      throw const FormatException('Cash position has no holdings');
    }
    return CashPositionDto(
      holdings: [
        for (final Object? item in rawHoldings)
          if (item is Map) _holding(item),
      ],
    );
  }

  CashPosition toEntity() {
    return CashPosition(holdings: holdings);
  }
}

CashHolding _holding(Map<dynamic, dynamic> json) {
  final InvoiceCurrency? currency = InvoiceCurrency.fromApi(
    _string(json['currency']),
  );
  if (currency == null) {
    throw FormatException('Unknown currency ${json['currency']}');
  }
  return CashHolding(
    currency: currency,
    collected: _string(json['collected']),
    handedOver: _string(json['handedOver']),
    held: _string(json['held']),
  );
}

String _string(Object? value) {
  if (value is String) {
    return value;
  }
  throw FormatException('Expected text, received $value');
}
