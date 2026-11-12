import 'package:injectable/injectable.dart';
import 'package:pharmacy/data/local/working_invoice_codec.dart';
import 'package:pharmacy/domain/entities/invoice/working_invoice.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Device copy of the unsent invoice, kept per pharmacy.
@lazySingleton
class WorkingInvoiceStore {
  WorkingInvoiceStore(this._preferences);

  final SharedPreferences _preferences;

  /// Reads the saved lines. Corrupt data becomes an empty invoice.
  WorkingInvoice read(int pharmacyId) {
    final String? raw = _preferences.getString(_key(pharmacyId));
    if (raw == null || raw.isEmpty) {
      return const WorkingInvoice.empty();
    }
    try {
      return WorkingInvoiceCodec.decode(raw);
    } on FormatException {
      return const WorkingInvoice.empty();
    } on TypeError {
      return const WorkingInvoice.empty();
    } on ArgumentError {
      return const WorkingInvoice.empty();
    }
  }

  /// Persists the lines. An empty invoice is removed so nothing is sent later.
  Future<bool> write(int pharmacyId, WorkingInvoice invoice) {
    if (invoice.isEmpty) {
      return _preferences.remove(_key(pharmacyId));
    }
    return _preferences.setString(
      _key(pharmacyId),
      WorkingInvoiceCodec.encode(invoice),
    );
  }

  static String _key(int pharmacyId) {
    return 'pharmacy_working_invoice_$pharmacyId';
  }
}
