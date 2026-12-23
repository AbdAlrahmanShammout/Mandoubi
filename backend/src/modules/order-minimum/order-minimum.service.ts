import { Injectable } from '@nestjs/common';
import { InvalidStateException } from '@/common/exceptions/invalid-state.exception';
import { ORDER_MINIMUM_CATEGORIES } from '@/modules/order-minimum/constants/order-minimum-categories.constant';
import { ReplaceOrderMinimumInput, ReplaceOrderMinimumItemInput } from '@/modules/order-minimum/defs/order-minimum-service.defs';
import { OrderMinimumEntity } from '@/modules/order-minimum/entity/order-minimum.entity';
import { OrderMinimumRepository } from '@/modules/order-minimum/repository/order-minimum.repository';
import { MONEY_PATTERN } from '@/modules/product/constants/money.constant';
import { ProductCategory } from '@/modules/product/enum/product-category.enum';

const OPEN_SYP = '0.00';
const OPEN_USD = '0.00';

/**
 * The minimum invoice value for each product category.
 */
@Injectable()
export class OrderMinimumService {
  constructor(private readonly orderMinimumRepository: OrderMinimumRepository) {}
  /**
   * Loads the saved floors. A missing category is zero, so any positive amount is enough.
   */
  async listOrderMinimums(): Promise<OrderMinimumEntity[]> {
    const saved = await this.orderMinimumRepository.findAll();
    return ORDER_MINIMUM_CATEGORIES.map((category) => this.readCategory(saved, category));
  }
  /**
   * Replaces the floors of every category. Zero is allowed.
   */
  async replaceOrderMinimums(input: ReplaceOrderMinimumInput): Promise<OrderMinimumEntity[]> {
    this.assertComplete(input.items);
    for (const item of input.items) {
      this.assertAmount(item.minimumSyp);
      this.assertAmount(item.minimumUsd);
    }
    await this.orderMinimumRepository.saveAll(input.items);
    return this.listOrderMinimums();
  }
  private readCategory(saved: readonly OrderMinimumEntity[], category: ProductCategory): OrderMinimumEntity {
    return saved.find((item) => item.category === category) ?? new OrderMinimumEntity({ category, minimumSyp: OPEN_SYP, minimumUsd: OPEN_USD, updatedAt: null });
  }
  private assertComplete(items: readonly ReplaceOrderMinimumItemInput[]): void {
    const categories = items.map((item) => item.category);
    const unique = new Set(categories);
    const hasEveryCategory = ORDER_MINIMUM_CATEGORIES.every((category) => unique.has(category));
    if (unique.size !== ORDER_MINIMUM_CATEGORIES.length || !hasEveryCategory) {
      throw new InvalidStateException({ message: 'Each invoice category needs its own minimum', code: 'ORDER_MINIMUM_INVALID' });
    }
  }
  private assertAmount(value: string): void {
    if (!MONEY_PATTERN.test(value) || Number(value) < 0) {
      throw new InvalidStateException({ message: 'The order minimum must be zero or greater', code: 'ORDER_MINIMUM_INVALID' });
    }
  }
}
