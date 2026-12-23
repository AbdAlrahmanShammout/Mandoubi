import 'package:pharmacy/data/dto/invoice/order_minimum_item_dto.dart';
import 'package:pharmacy/domain/entities/invoice/order_minimum.dart';

/// Floors returned by `GET /pharmacy/order-minimum`.
class OrderMinimumDto {
  const OrderMinimumDto({required this.items});

  final List<OrderMinimumItemDto> items;

  factory OrderMinimumDto.fromJson(Map<String, dynamic> json) {
    final Object? items = json['items'];
    if (items is! List) {
      throw const FormatException('Order minimum');
    }
    return OrderMinimumDto(
      items: [
        for (final Object? item in items)
          if (item is Map)
            OrderMinimumItemDto.fromJson(Map<String, dynamic>.from(item))
          else
            throw const FormatException('Order minimum'),
      ],
    );
  }

  OrderMinimum toEntity() {
    return OrderMinimum([
      for (final OrderMinimumItemDto item in items) item.toEntity(),
    ]);
  }
}
