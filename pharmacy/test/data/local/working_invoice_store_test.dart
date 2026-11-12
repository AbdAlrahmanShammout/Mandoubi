import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy/data/local/working_invoice_codec.dart';
import 'package:pharmacy/data/local/working_invoice_store.dart';
import 'package:pharmacy/domain/entities/catalog/catalog_enums.dart';
import 'package:pharmacy/domain/entities/catalog/catalog_product.dart';
import 'package:pharmacy/domain/entities/invoice/working_invoice.dart';
import 'package:pharmacy/domain/entities/invoice/working_invoice_line.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the unsent invoice survives for the same pharmacy only', () async {
    SharedPreferences.setMockInitialValues({});
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    final WorkingInvoiceStore store = WorkingInvoiceStore(preferences);
    final WorkingInvoice invoice = WorkingInvoice([
      WorkingInvoiceLine(product: _product(), paidQuantity: 4),
    ]);
    expect(await store.write(7, invoice), isTrue);
    final WorkingInvoice loaded = store.read(7);
    expect(loaded.lines.single.paidQuantity, 4);
    expect(loaded.lines.single.product.name, 'باراسيتامول 500');
    expect(loaded.lines.single.product.offerPaidUnits, 4);
    expect(store.read(8).isEmpty, isTrue);
    expect(await store.write(7, const WorkingInvoice.empty()), isTrue);
    expect(store.read(7).isEmpty, isTrue);
  });

  test('corrupt saved lines open as an empty invoice', () async {
    SharedPreferences.setMockInitialValues({'pharmacy_working_invoice_7': '{'});
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    final WorkingInvoiceStore store = WorkingInvoiceStore(preferences);
    expect(store.read(7).isEmpty, isTrue);
    expect(() => WorkingInvoiceCodec.decode('{}'), throwsFormatException);
  });
}

CatalogProduct _product() {
  return CatalogProduct(
    id: 1,
    name: 'باراسيتامول 500',
    barcode: '6281000000001',
    manufacturerName: 'ابن الهيثم',
    activeIngredient: 'Paracetamol',
    imageUrl: null,
    category: ProductCategory.nationalMedicine,
    saleUnit: SaleUnit.pack,
    availability: ProductAvailability.available,
    status: ProductStatus.active,
    invoiceCurrency: InvoiceCurrency.syp,
    pharmacyUnitPrice: '15000.00',
    consumerUnitPrice: '20000.00',
    minimumOrderQuantity: 1,
    maximumOrderQuantity: 20,
    availableQuantity: 16,
    limitedQuantity: true,
    offerActive: true,
    offerPaidUnits: 4,
    offerFreeUnits: 1,
    offerStartsAt: DateTime.utc(2026, 11, 1),
    offerEndsAt: DateTime.utc(2026, 11, 30),
  );
}
