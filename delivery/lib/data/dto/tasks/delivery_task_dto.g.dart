// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'delivery_task_dto.dart';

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

AssignedInvoiceDto _$AssignedInvoiceDtoFromJson(Map<String, dynamic> json) =>
    AssignedInvoiceDto(
      id: (json['id'] as num).toInt(),
      orderId: (json['orderId'] as num).toInt(),
      category: json['category'] as String,
      status: json['status'] as String,
      totals: (json['totals'] as List<dynamic>)
          .map((e) => MoneyTotalDto.fromJson(e as Map<String, dynamic>))
          .toList(),
    );

Map<String, dynamic> _$AssignedInvoiceDtoToJson(AssignedInvoiceDto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'orderId': instance.orderId,
      'category': instance.category,
      'status': instance.status,
      'totals': instance.totals.map((e) => e.toJson()).toList(),
    };

DeliveryTaskDto _$DeliveryTaskDtoFromJson(Map<String, dynamic> json) =>
    DeliveryTaskDto(
      id: (json['id'] as num).toInt(),
      invoiceId: (json['invoiceId'] as num).toInt(),
      orderId: (json['orderId'] as num).toInt(),
      driverId: (json['driverId'] as num).toInt(),
      pharmacyName: json['pharmacyName'] as String,
      pharmacyMobile: json['pharmacyMobile'] as String,
      pharmacyAddress: json['pharmacyAddress'] as String,
      invoice: AssignedInvoiceDto.fromJson(
        json['invoice'] as Map<String, dynamic>,
      ),
    );

Map<String, dynamic> _$DeliveryTaskDtoToJson(DeliveryTaskDto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'invoiceId': instance.invoiceId,
      'orderId': instance.orderId,
      'driverId': instance.driverId,
      'pharmacyName': instance.pharmacyName,
      'pharmacyMobile': instance.pharmacyMobile,
      'pharmacyAddress': instance.pharmacyAddress,
      'invoice': instance.invoice.toJson(),
    };
