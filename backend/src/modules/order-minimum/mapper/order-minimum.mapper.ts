import { OrderMinimum } from '@prisma/client';
import { OrderMinimumEntity } from '@/modules/order-minimum/entity/order-minimum.entity';
import { ProductCategory } from '@/modules/product/enum/product-category.enum';
import { formatMoney } from '@/modules/product/helpers/syp-price.helper';

/**
 * Maps an order-minimum row to the domain entity.
 */
export class OrderMinimumMapper {
  /**
   * Copies the persistence payload into an order-minimum entity.
   */
  static toEntity(payload: OrderMinimum): OrderMinimumEntity {
    return new OrderMinimumEntity({
      category: payload.category as ProductCategory,
      minimumSyp: formatMoney(payload.minimumSyp),
      minimumUsd: formatMoney(payload.minimumUsd),
      updatedAt: payload.updatedAt,
    });
  }
}
