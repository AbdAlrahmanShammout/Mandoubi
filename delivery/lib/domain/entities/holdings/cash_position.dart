import 'package:delivery/domain/entities/holdings/cash_holding.dart';

/// The signed-in driver's cash, grouped by currency.
class CashPosition {
  const CashPosition({required this.holdings});

  final List<CashHolding> holdings;
}
