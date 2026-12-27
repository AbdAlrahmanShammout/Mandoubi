import 'dart:convert';

import 'package:pharmacy/domain/entities/catalog/catalog_enums.dart';
import 'package:pharmacy/domain/entities/catalog/catalog_product.dart';
import 'package:pharmacy/domain/entities/invoice/working_invoice.dart';
import 'package:pharmacy/domain/entities/invoice/working_invoice_line.dart';

/// JSON for the unsent invoice. The server has no draft of these lines.
abstract final class WorkingInvoiceCodec {
  static String encode(WorkingInvoice invoice) {
    return jsonEncode([
      for (final WorkingInvoiceLine line in invoice.lines)
        {
          'paidQuantity': line.paidQuantity,
          'product': _productToJson(line.product),
        },
    ]);
  }

  static WorkingInvoice decode(String raw) {
    final Object? decoded = jsonDecode(raw);
    if (decoded is! List) {
      throw const FormatException('Working invoice is not a list');
    }
    return WorkingInvoice([
      for (final Object? item in decoded) _lineFromJson(item),
    ]);
  }

  static Map<String, Object?> _productToJson(CatalogProduct product) {
    return {
      'id': product.id,
      'name': product.name,
      'barcode': product.barcode,
      'manufacturerName': product.manufacturerName,
      'activeIngredient': product.activeIngredient,
      'description': product.description,
      'imageUrl': product.imageUrl,
      'category': product.category.apiValue,
      'availability': product.availability.apiValue,
      'status': product.status.apiValue,
      'invoiceCurrency': product.invoiceCurrency.apiValue,
      'pharmacyUnitPrice': product.pharmacyUnitPrice,
      'consumerUnitPrice': product.consumerUnitPrice,
      'minimumOrderQuantity': product.minimumOrderQuantity,
      'maximumOrderQuantity': product.maximumOrderQuantity,
      'availableQuantity': product.availableQuantity,
      'limitedQuantity': product.limitedQuantity,
      'offerActive': product.offerActive,
      'offerPaidUnits': product.offerPaidUnits,
      'offerFreeUnits': product.offerFreeUnits,
      'offerStartsAt': product.offerStartsAt?.toUtc().toIso8601String(),
      'offerEndsAt': product.offerEndsAt?.toUtc().toIso8601String(),
    };
  }

  static WorkingInvoiceLine _lineFromJson(Object? item) {
    if (item is! Map) {
      throw const FormatException('Invoice line is not an object');
    }
    final Object? paid = item['paidQuantity'];
    if (paid is! int || paid < 1) {
      throw const FormatException('Paid quantity is missing');
    }
    return WorkingInvoiceLine(
      product: _productFromJson(item['product']),
      paidQuantity: paid,
    );
  }

  static CatalogProduct _productFromJson(Object? raw) {
    if (raw is! Map) {
      throw const FormatException('Invoice product is not an object');
    }
    return CatalogProduct(
      id: _int(raw, 'id'),
      name: _string(raw, 'name'),
      barcode: _string(raw, 'barcode'),
      manufacturerName: _string(raw, 'manufacturerName'),
      activeIngredient: _string(raw, 'activeIngredient'),
      description: raw['description'] is String ? raw['description'] as String : '',
      imageUrl: raw['imageUrl'] as String?,
      category: _enum(ProductCategory.fromApi(raw['category'] as String)),
      availability: _enum(
        ProductAvailability.fromApi(raw['availability'] as String),
      ),
      status: _enum(ProductStatus.fromApi(raw['status'] as String)),
      invoiceCurrency: _enum(
        InvoiceCurrency.fromApi(raw['invoiceCurrency'] as String),
      ),
      pharmacyUnitPrice: _string(raw, 'pharmacyUnitPrice'),
      consumerUnitPrice: _string(raw, 'consumerUnitPrice'),
      minimumOrderQuantity: _int(raw, 'minimumOrderQuantity'),
      maximumOrderQuantity: _int(raw, 'maximumOrderQuantity'),
      availableQuantity: _int(raw, 'availableQuantity'),
      limitedQuantity: raw['limitedQuantity'] as bool,
      offerActive: raw['offerActive'] as bool,
      offerPaidUnits: raw['offerPaidUnits'] as int?,
      offerFreeUnits: raw['offerFreeUnits'] as int?,
      offerStartsAt: _date(raw['offerStartsAt']),
      offerEndsAt: _date(raw['offerEndsAt']),
    );
  }

  static T _enum<T>(T? value) {
    if (value == null) {
      throw const FormatException('Unknown invoice product value');
    }
    return value;
  }

  static String _string(Map<dynamic, dynamic> json, String key) {
    final Object? value = json[key];
    if (value is! String) {
      throw FormatException('Missing $key');
    }
    return value;
  }

  static int _int(Map<dynamic, dynamic> json, String key) {
    final Object? value = json[key];
    if (value is! int) {
      throw FormatException('Missing $key');
    }
    return value;
  }

  static DateTime? _date(Object? value) {
    if (value == null) {
      return null;
    }
    if (value is! String) {
      throw const FormatException('Offer date is not a string');
    }
    return DateTime.parse(value);
  }
}
