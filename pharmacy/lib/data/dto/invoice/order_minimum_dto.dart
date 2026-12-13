import 'package:pharmacy/domain/entities/invoice/order_minimum.dart';

/// Floors returned by `GET /pharmacy/order-minimum`.
class OrderMinimumDto {
  const OrderMinimumDto({required this.minimumSyp, required this.minimumUsd});

  final String minimumSyp;
  final String minimumUsd;

  factory OrderMinimumDto.fromJson(Map<String, dynamic> json) {
    final Object? minimumSyp = json['minimumSyp'];
    final Object? minimumUsd = json['minimumUsd'];
    if (minimumSyp is! String || minimumUsd is! String) {
      throw const FormatException('Order minimum');
    }
    return OrderMinimumDto(minimumSyp: minimumSyp, minimumUsd: minimumUsd);
  }

  OrderMinimum toEntity() {
    return OrderMinimum(minimumSyp: minimumSyp, minimumUsd: minimumUsd);
  }
}
