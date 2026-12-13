import 'package:flutter_test/flutter_test.dart';
import 'package:delivery/domain/entities/tasks/assigned_invoice.dart';
import 'package:delivery/domain/entities/tasks/delivery_task.dart';
import 'package:delivery/domain/entities/tasks/invoice_currency.dart';
import 'package:delivery/domain/entities/tasks/money_total.dart';
import 'package:delivery/domain/entities/tasks/pharmacy_stop.dart';
import 'package:delivery/domain/entities/tasks/product_category.dart';

void main() {
  test('stops follow the server order and keep a pharmacy together', () {
    final List<PharmacyStop> stops = groupAssignedTasks([
      _task(id: 1, invoiceId: 10, pharmacy: 'النور'),
      _task(id: 2, invoiceId: 11, pharmacy: 'الشفاء'),
      _task(id: 3, invoiceId: 12, pharmacy: 'النور'),
    ]);
    expect(stops.map((PharmacyStop stop) => stop.name), ['النور', 'الشفاء']);
    expect(stops.first.tasks.map((DeliveryTask task) => task.invoiceId), [
      10,
      12,
    ]);
  });

  test('an assigned invoice is collected and a paid one is not', () {
    expect(_invoice('APPROVED').hasAmountToCollect, isTrue);
    expect(_invoice('ASSIGNED').hasAmountToCollect, isTrue);
    expect(_invoice('OUT_FOR_DELIVERY').hasAmountToCollect, isTrue);
    expect(_invoice('DELIVERED_UNPAID').hasAmountToCollect, isTrue);
    expect(_invoice('DELIVERED_PAID').hasAmountToCollect, isFalse);
    expect(_invoice('NOT_DELIVERED').hasAmountToCollect, isFalse);
  });
}

DeliveryTask _task({
  required int id,
  required int invoiceId,
  required String pharmacy,
}) {
  return DeliveryTask(
    id: id,
    invoiceId: invoiceId,
    orderId: 4,
    driverId: 2,
    pharmacyName: pharmacy,
    pharmacyMobile: pharmacy,
    pharmacyAddress: 'حمص',
    invoice: _invoice('ASSIGNED', id: invoiceId),
  );
}

AssignedInvoice _invoice(String status, {int id = 1}) {
  return AssignedInvoice(
    id: id,
    orderId: 4,
    category: ProductCategory.nationalMedicine,
    status: status,
    totals: const [MoneyTotal(currency: InvoiceCurrency.syp, amount: '10.00')],
  );
}
