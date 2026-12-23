import 'package:dartz/dartz.dart';
import 'package:pharmacy/domain/entities/catalog/catalog_enums.dart';
import 'package:pharmacy/domain/entities/catalog/catalog_product.dart';
import 'package:pharmacy/domain/entities/invoice/category_order_minimum.dart';
import 'package:pharmacy/domain/entities/invoice/invoice_money_total.dart';
import 'package:pharmacy/domain/entities/invoice/order_minimum.dart';
import 'package:pharmacy/domain/entities/invoice/money_amount.dart';
import 'package:pharmacy/domain/entities/invoice/working_invoice_line.dart';
import 'package:pharmacy/domain/failure/failure.dart';

/// Lines that will become one category invoice after submit.
class WorkingInvoiceGroup {
  const WorkingInvoiceGroup({required this.category, required this.lines});

  final ProductCategory category;
  final List<WorkingInvoiceLine> lines;
}

/// The unsent invoice stored on the device. One line per product.
class WorkingInvoice {
  const WorkingInvoice(this.lines);

  const WorkingInvoice.empty() : lines = const [];

  static const int maxLines = 100;
  static const List<ProductCategory> groupOrder = [
    ProductCategory.nationalMedicine,
    ProductCategory.foreignMedicine,
    ProductCategory.accessory,
  ];

  final List<WorkingInvoiceLine> lines;

  int get lineCount => lines.length;

  bool get isEmpty => lines.isEmpty;

  bool get isNotEmpty => lines.isNotEmpty;

  /// True when any line's paid plus free quantity exceeds primary stock.
  bool hasStockWarningAt(DateTime now) {
    return lines.any((WorkingInvoiceLine line) => line.exceedsStockAt(now));
  }

  /// Groups that have lines, in the server split order.
  List<WorkingInvoiceGroup> get groups {
    return [
      for (final ProductCategory category in groupOrder)
        if (lines.any(
          (WorkingInvoiceLine line) => line.product.category == category,
        ))
          WorkingInvoiceGroup(
            category: category,
            lines: [
              for (final WorkingInvoiceLine line in lines)
                if (line.product.category == category) line,
            ],
          ),
    ];
  }

  /// True when every category invoice clears its own floors.
  bool clearsMinimum(OrderMinimum minimum) {
    return unclearedCategories(minimum).isEmpty;
  }

  /// Categories whose invoice is still at or under its floors.
  List<ProductCategory> unclearedCategories(OrderMinimum minimum) {
    return [
      for (final WorkingInvoiceGroup group in groups)
        if (!_groupClears(group, minimum.forCategory(group.category)))
          group.category,
    ];
  }

  /// One total per currency present. Currencies are never added together.
  List<InvoiceMoneyTotal> get totals {
    return [
      for (final InvoiceCurrency currency in InvoiceCurrency.values)
        if (lines.any(
          (WorkingInvoiceLine line) => line.product.invoiceCurrency == currency,
        ))
          InvoiceMoneyTotal(
            currency: currency,
            amount: MoneyAmount.sum([
              for (final WorkingInvoiceLine line in lines)
                if (line.product.invoiceCurrency == currency) line.lineAmount,
            ]),
          ),
    ];
  }

  /// Adds a product, or raises the existing line's paid quantity by one.
  Either<Failure, WorkingInvoice> addProduct(CatalogProduct product) {
    if (!product.canOrder) {
      return const Left(ValidationFailure('هذا المنتج غير متاح'));
    }
    if (!_hasValidLimits(product)) {
      return const Left(ValidationFailure('حد الطلب غير صالح'));
    }
    final int index = _indexOf(product.id);
    if (index >= 0) {
      return _increase(index, product);
    }
    if (lines.length >= maxLines) {
      return const Left(ValidationFailure('الفاتورة وصلت إلى 100 منتج'));
    }
    return Right(
      WorkingInvoice([
        ...lines,
        WorkingInvoiceLine(
          product: product,
          paidQuantity: _lowerBound(product),
        ),
      ]),
    );
  }

  /// Stops the paid quantity at the product minimum and maximum.
  Either<Failure, WorkingInvoice> changePaidQuantity({
    required int productId,
    required int paidQuantity,
  }) {
    final int index = _indexOf(productId);
    if (index < 0) {
      return const Left(ValidationFailure('المنتج غير موجود في الفاتورة'));
    }
    final WorkingInvoiceLine line = lines[index];
    final int next = paidQuantity.clamp(
      _lowerBound(line.product),
      _upperBound(line.product),
    );
    return Right(_replace(index, line.copyWith(paidQuantity: next)));
  }

  /// Drops a line on the device. This is not a server cancel.
  WorkingInvoice removeProduct(int productId) {
    return WorkingInvoice([
      for (final WorkingInvoiceLine line in lines)
        if (line.product.id != productId) line,
    ]);
  }

  Either<Failure, WorkingInvoice> _increase(int index, CatalogProduct product) {
    final WorkingInvoiceLine line = lines[index];
    if (line.paidQuantity >= _upperBound(product)) {
      return const Left(ValidationFailure('الكمية وصلت إلى الحد الأعلى'));
    }
    return Right(
      _replace(
        index,
        WorkingInvoiceLine(
          product: product,
          paidQuantity: line.paidQuantity + 1,
        ),
      ),
    );
  }

  WorkingInvoice _replace(int index, WorkingInvoiceLine line) {
    final List<WorkingInvoiceLine> next = [...lines];
    next[index] = line;
    return WorkingInvoice(next);
  }

  int _indexOf(int productId) {
    return lines.indexWhere(
      (WorkingInvoiceLine line) => line.product.id == productId,
    );
  }

  static bool _hasValidLimits(CatalogProduct product) {
    return product.maximumOrderQuantity >= 1 &&
        product.minimumOrderQuantity <= product.maximumOrderQuantity;
  }

  static int _lowerBound(CatalogProduct product) {
    return product.minimumOrderQuantity < 1 ? 1 : product.minimumOrderQuantity;
  }

  static int _upperBound(CatalogProduct product) {
    final int lower = _lowerBound(product);
    return product.maximumOrderQuantity < lower
        ? lower
        : product.maximumOrderQuantity;
  }

  String _currencyTotal(InvoiceCurrency currency) {
    return MoneyAmount.sum([
      for (final WorkingInvoiceLine line in lines)
        if (line.product.invoiceCurrency == currency) line.lineAmount,
    ]);
  }

  static bool _groupClears(
    WorkingInvoiceGroup group,
    CategoryOrderMinimum minimum,
  ) {
    final String sypTotal = _groupCurrencyTotal(group, InvoiceCurrency.syp);
    final String usdTotal = _groupCurrencyTotal(group, InvoiceCurrency.usd);
    return MoneyAmount.isGreaterThan(sypTotal, minimum.minimumSyp) ||
        MoneyAmount.isGreaterThan(usdTotal, minimum.minimumUsd);
  }

  static String _groupCurrencyTotal(
    WorkingInvoiceGroup group,
    InvoiceCurrency currency,
  ) {
    return MoneyAmount.sum([
      for (final WorkingInvoiceLine line in group.lines)
        if (line.product.invoiceCurrency == currency) line.lineAmount,
    ]);
  }
}
