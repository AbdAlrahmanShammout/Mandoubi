import { OrderMinimumZodType } from '@/modules/order-minimum/zod/order-minimum.zod';

/**
 * Minimum order value. A pharmacy may send an order when either currency is above its floor.
 */
export class OrderMinimumEntity {
  minimumSyp!: string;
  minimumUsd!: string;
  updatedAt!: Date | null;
  constructor(data: OrderMinimumZodType) {
    Object.assign(this, data);
  }
}
