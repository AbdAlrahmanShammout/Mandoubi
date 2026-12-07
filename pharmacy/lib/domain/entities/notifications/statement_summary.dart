/// Outstanding balance and unpaid invoices for the signed-in pharmacy.
class StatementSummary {
  const StatementSummary({
    required this.pharmacyName,
    required this.currencies,
    required this.unpaidInvoices,
  });

  final String pharmacyName;
  final List<CurrencyBalance> currencies;
  final List<UnpaidInvoiceSummary> unpaidInvoices;
}

/// Outstanding amount in one currency.
class CurrencyBalance {
  const CurrencyBalance({required this.currency, required this.outstanding});

  final String currency;
  final String outstanding;
}

/// One delivered invoice that still has money due.
class UnpaidInvoiceSummary {
  const UnpaidInvoiceSummary({
    required this.invoiceId,
    required this.orderId,
    required this.currency,
    required this.amount,
  });

  final int invoiceId;
  final int orderId;
  final String currency;
  final String amount;
}
