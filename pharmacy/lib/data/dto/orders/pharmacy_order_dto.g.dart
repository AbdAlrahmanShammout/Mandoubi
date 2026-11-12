// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pharmacy_order_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PharmacyInvoiceItemDto _$PharmacyInvoiceItemDtoFromJson(
  Map<String, dynamic> json,
) => PharmacyInvoiceItemDto(
  id: (json['id'] as num).toInt(),
  productId: (json['productId'] as num).toInt(),
  productName: json['productName'] as String,
  barcode: json['barcode'] as String,
  saleUnit: json['saleUnit'] as String,
  paidQuantity: (json['paidQuantity'] as num).toInt(),
  freeQuantity: (json['freeQuantity'] as num).toInt(),
  totalQuantity: (json['totalQuantity'] as num).toInt(),
  unitPrice: json['unitPrice'] as String,
  consumerUnitPrice: json['consumerUnitPrice'] as String,
  currency: json['currency'] as String,
  lineAmount: json['lineAmount'] as String,
  primaryWarehouseId: (json['primaryWarehouseId'] as num).toInt(),
  offerPaidUnits: (json['offerPaidUnits'] as num?)?.toInt(),
  offerFreeUnits: (json['offerFreeUnits'] as num?)?.toInt(),
  createdAt: DateTime.parse(json['createdAt'] as String),
  updatedAt: DateTime.parse(json['updatedAt'] as String),
);

Map<String, dynamic> _$PharmacyInvoiceItemDtoToJson(
  PharmacyInvoiceItemDto instance,
) => <String, dynamic>{
  'id': instance.id,
  'productId': instance.productId,
  'productName': instance.productName,
  'barcode': instance.barcode,
  'saleUnit': instance.saleUnit,
  'paidQuantity': instance.paidQuantity,
  'freeQuantity': instance.freeQuantity,
  'totalQuantity': instance.totalQuantity,
  'unitPrice': instance.unitPrice,
  'consumerUnitPrice': instance.consumerUnitPrice,
  'currency': instance.currency,
  'lineAmount': instance.lineAmount,
  'primaryWarehouseId': instance.primaryWarehouseId,
  'offerPaidUnits': instance.offerPaidUnits,
  'offerFreeUnits': instance.offerFreeUnits,
  'createdAt': instance.createdAt.toIso8601String(),
  'updatedAt': instance.updatedAt.toIso8601String(),
};

PharmacyInvoiceDto _$PharmacyInvoiceDtoFromJson(Map<String, dynamic> json) =>
    PharmacyInvoiceDto(
      id: (json['id'] as num).toInt(),
      orderId: (json['orderId'] as num).toInt(),
      category: json['category'] as String,
      status: json['status'] as String,
      rejectionReasonId: (json['rejectionReasonId'] as num?)?.toInt(),
      rejectionReasonLabel: json['rejectionReasonLabel'] as String?,
      customReason: json['customReason'] as String?,
      totals: (json['totals'] as List<dynamic>)
          .map((e) => MoneyTotalDto.fromJson(e as Map<String, dynamic>))
          .toList(),
      items: (json['items'] as List<dynamic>)
          .map(
            (e) => PharmacyInvoiceItemDto.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );

Map<String, dynamic> _$PharmacyInvoiceDtoToJson(PharmacyInvoiceDto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'orderId': instance.orderId,
      'category': instance.category,
      'status': instance.status,
      'rejectionReasonId': instance.rejectionReasonId,
      'rejectionReasonLabel': instance.rejectionReasonLabel,
      'customReason': instance.customReason,
      'totals': instance.totals,
      'items': instance.items,
      'createdAt': instance.createdAt.toIso8601String(),
      'updatedAt': instance.updatedAt.toIso8601String(),
    };

PharmacyOrderDto _$PharmacyOrderDtoFromJson(Map<String, dynamic> json) =>
    PharmacyOrderDto(
      id: (json['id'] as num).toInt(),
      pharmacyId: (json['pharmacyId'] as num).toInt(),
      pharmacyName: json['pharmacyName'] as String,
      status: json['status'] as String,
      invoiceCount: (json['invoiceCount'] as num).toInt(),
      totals: (json['totals'] as List<dynamic>)
          .map((e) => MoneyTotalDto.fromJson(e as Map<String, dynamic>))
          .toList(),
      invoices: (json['invoices'] as List<dynamic>)
          .map((e) => PharmacyInvoiceDto.fromJson(e as Map<String, dynamic>))
          .toList(),
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );

Map<String, dynamic> _$PharmacyOrderDtoToJson(PharmacyOrderDto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'pharmacyId': instance.pharmacyId,
      'pharmacyName': instance.pharmacyName,
      'status': instance.status,
      'invoiceCount': instance.invoiceCount,
      'totals': instance.totals,
      'invoices': instance.invoices,
      'createdAt': instance.createdAt.toIso8601String(),
      'updatedAt': instance.updatedAt.toIso8601String(),
    };
