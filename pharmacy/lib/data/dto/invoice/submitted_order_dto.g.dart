// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'submitted_order_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MoneyTotalDto _$MoneyTotalDtoFromJson(Map<String, dynamic> json) =>
    MoneyTotalDto(
      currency: json['currency'] as String,
      amount: json['amount'] as String,
    );

Map<String, dynamic> _$MoneyTotalDtoToJson(MoneyTotalDto instance) =>
    <String, dynamic>{'currency': instance.currency, 'amount': instance.amount};

SubmittedInvoiceDto _$SubmittedInvoiceDtoFromJson(Map<String, dynamic> json) =>
    SubmittedInvoiceDto(
      id: (json['id'] as num).toInt(),
      orderId: (json['orderId'] as num).toInt(),
      category: json['category'] as String,
      status: json['status'] as String,
      totals: (json['totals'] as List<dynamic>)
          .map((e) => MoneyTotalDto.fromJson(e as Map<String, dynamic>))
          .toList(),
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );

Map<String, dynamic> _$SubmittedInvoiceDtoToJson(
  SubmittedInvoiceDto instance,
) => <String, dynamic>{
  'id': instance.id,
  'orderId': instance.orderId,
  'category': instance.category,
  'status': instance.status,
  'totals': instance.totals,
  'createdAt': instance.createdAt.toIso8601String(),
  'updatedAt': instance.updatedAt.toIso8601String(),
};

SubmittedOrderDto _$SubmittedOrderDtoFromJson(Map<String, dynamic> json) =>
    SubmittedOrderDto(
      id: (json['id'] as num).toInt(),
      pharmacyId: (json['pharmacyId'] as num).toInt(),
      pharmacyName: json['pharmacyName'] as String,
      status: json['status'] as String,
      invoiceCount: (json['invoiceCount'] as num).toInt(),
      totals: (json['totals'] as List<dynamic>)
          .map((e) => MoneyTotalDto.fromJson(e as Map<String, dynamic>))
          .toList(),
      invoices: (json['invoices'] as List<dynamic>)
          .map((e) => SubmittedInvoiceDto.fromJson(e as Map<String, dynamic>))
          .toList(),
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );

Map<String, dynamic> _$SubmittedOrderDtoToJson(SubmittedOrderDto instance) =>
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
