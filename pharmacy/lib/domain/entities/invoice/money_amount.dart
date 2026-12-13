/// Decimal money with two fraction digits, rounded half up.
///
/// Amounts stay decimal strings so a currency is never converted or combined.
abstract final class MoneyAmount {
  static const int _centsPerUnit = 100;

  /// Multiplies a unit price by an integer quantity.
  static String multiply(String unitPrice, int quantity) {
    final BigInt cents = _toCents(unitPrice) * BigInt.from(quantity);
    return _fromCents(cents);
  }

  /// True when the left amount is strictly greater than the right.
  static bool isGreaterThan(String left, String right) {
    return _toCents(left) > _toCents(right);
  }

  /// Adds amounts that already use the same currency.
  static String sum(Iterable<String> amounts) {
    final BigInt cents = amounts.fold(
      BigInt.zero,
      (BigInt total, String amount) => total + _toCents(amount),
    );
    return _fromCents(cents);
  }

  static BigInt _toCents(String amount) {
    final bool negative = amount.startsWith('-');
    final String raw = negative ? amount.substring(1) : amount;
    final List<String> parts = raw.split('.');
    if (parts.isEmpty || parts.length > 2 || !_isDigits(parts.first)) {
      throw FormatException('Invalid money $amount');
    }
    final String fraction = parts.length == 2 ? parts[1] : '';
    if (fraction.isNotEmpty && !_isDigits(fraction)) {
      throw FormatException('Invalid money $amount');
    }
    final String padded = fraction.padRight(3, '0');
    final int wholeCents = int.parse(padded.substring(0, 2));
    final int roundDigit = int.parse(padded[2]);
    var cents =
        BigInt.parse(parts.first.isEmpty ? '0' : parts.first) *
            BigInt.from(_centsPerUnit) +
        BigInt.from(wholeCents);
    if (roundDigit >= 5) {
      cents += BigInt.one;
    }
    return negative ? -cents : cents;
  }

  static String _fromCents(BigInt cents) {
    final bool negative = cents.isNegative;
    final BigInt absolute = cents.abs();
    final BigInt whole = absolute ~/ BigInt.from(_centsPerUnit);
    final String fraction = (absolute % BigInt.from(_centsPerUnit))
        .toString()
        .padLeft(2, '0');
    return '${negative ? '-' : ''}$whole.$fraction';
  }

  static bool _isDigits(String value) {
    return value.isEmpty || RegExp(r'^\d+$').hasMatch(value);
  }
}
