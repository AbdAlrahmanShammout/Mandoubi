import { Injectable } from '@nestjs/common';
import { InvalidStateException } from '@/common/exceptions/invalid-state.exception';
import { MONEY_PATTERN } from '@/modules/product/constants/money.constant';
import { OrderMinimumEntity } from '@/modules/order-minimum/entity/order-minimum.entity';
import { OrderMinimumRepository } from '@/modules/order-minimum/repository/order-minimum.repository';

const OPEN_MINIMUM = new OrderMinimumEntity({ minimumSyp: '0.00', minimumUsd: '0.00', updatedAt: null });

/**
 * The one minimum order value shared by every pharmacy.
 */
@Injectable()
export class OrderMinimumService {
  constructor(private readonly orderMinimumRepository: OrderMinimumRepository) {}
  /**
   * Loads the saved floors. Zero means any positive amount in that currency is enough.
   */
  async getOrderMinimum(): Promise<OrderMinimumEntity> {
    const current = await this.orderMinimumRepository.findCurrent();
    return current ?? OPEN_MINIMUM;
  }
  /**
   * Replaces both currency floors. Zero is allowed.
   */
  async replaceOrderMinimum(input: { readonly minimumSyp: string; readonly minimumUsd: string }): Promise<OrderMinimumEntity> {
    this.assertAmount(input.minimumSyp);
    this.assertAmount(input.minimumUsd);
    return this.orderMinimumRepository.save(input);
  }
  private assertAmount(value: string): void {
    if (!MONEY_PATTERN.test(value) || Number(value) < 0) {
      throw new InvalidStateException({ message: 'The order minimum must be zero or greater', code: 'ORDER_MINIMUM_INVALID' });
    }
  }
}
