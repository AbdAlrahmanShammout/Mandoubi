/// Currency stored on an invoice. Amounts in different currencies stay apart.
enum InvoiceCurrency {
  syp('SYP'),
  usd('USD');

  const InvoiceCurrency(this.apiValue);

  final String apiValue;

  static InvoiceCurrency? fromApi(String value) {
    for (final InvoiceCurrency currency in InvoiceCurrency.values) {
      if (currency.apiValue == value) {
        return currency;
      }
    }
    return null;
  }
}
