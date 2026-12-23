import { describe, expect, it } from '@jest/globals';
import { InvalidStateException } from '@/common/exceptions/invalid-state.exception';
import { SaveOrderMinimumRepoInput } from '@/modules/order-minimum/defs/order-minimum-repository.defs';
import { OrderMinimumEntity } from '@/modules/order-minimum/entity/order-minimum.entity';
import { OrderMinimumRepository } from '@/modules/order-minimum/repository/order-minimum.repository';
import { OrderMinimumService } from '@/modules/order-minimum/order-minimum.service';
import { ProductCategory } from '@/modules/product/enum/product-category.enum';

describe('order minimum service', () => {
  it('returns zero floors when a category has not been saved', async () => {
    const service = new OrderMinimumService(new MemoryOrderMinimumRepository());
    const actual = await service.listOrderMinimums();
    expect(actual.map((item) => item.category)).toEqual([ProductCategory.NATIONAL_MEDICINE, ProductCategory.FOREIGN_MEDICINE, ProductCategory.ACCESSORY]);
    expect(actual.every((item) => item.minimumSyp === '0.00' && item.minimumUsd === '0.00')).toBe(true);
  });
  it('saves a different floor for each invoice category', async () => {
    const repository = new MemoryOrderMinimumRepository();
    const service = new OrderMinimumService(repository);
    const actual = await service.replaceOrderMinimums({
      items: [
        { category: ProductCategory.NATIONAL_MEDICINE, minimumSyp: '100000', minimumUsd: '10' },
        { category: ProductCategory.FOREIGN_MEDICINE, minimumSyp: '200000', minimumUsd: '20' },
        { category: ProductCategory.ACCESSORY, minimumSyp: '50000', minimumUsd: '5' },
      ],
    });
    expect(actual.find((item) => item.category === ProductCategory.FOREIGN_MEDICINE)?.minimumUsd).toBe('20.00');
    expect(actual.find((item) => item.category === ProductCategory.ACCESSORY)?.minimumSyp).toBe('50000.00');
  });
  it('rejects a replacement that repeats a category', async () => {
    const service = new OrderMinimumService(new MemoryOrderMinimumRepository());
    await expect(
      service.replaceOrderMinimums({
        items: [
          { category: ProductCategory.NATIONAL_MEDICINE, minimumSyp: '1', minimumUsd: '1' },
          { category: ProductCategory.NATIONAL_MEDICINE, minimumSyp: '2', minimumUsd: '2' },
          { category: ProductCategory.ACCESSORY, minimumSyp: '3', minimumUsd: '3' },
        ],
      }),
    ).rejects.toBeInstanceOf(InvalidStateException);
  });
});

class MemoryOrderMinimumRepository extends OrderMinimumRepository {
  private rows: OrderMinimumEntity[] = [];
  async findAll(): Promise<OrderMinimumEntity[]> {
    return this.rows;
  }
  async saveAll(items: readonly SaveOrderMinimumRepoInput[]): Promise<OrderMinimumEntity[]> {
    this.rows = items.map((item) => new OrderMinimumEntity({ category: item.category, minimumSyp: formatSaved(item.minimumSyp), minimumUsd: formatSaved(item.minimumUsd), updatedAt: new Date() }));
    return this.rows;
  }
}

function formatSaved(value: string): string {
  return Number(value).toFixed(2);
}
