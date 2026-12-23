import { Injectable } from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { PrismaProviderService } from '@/providers/database/prisma/prisma-provider.service';
import { SaveOrderMinimumRepoInput } from '@/modules/order-minimum/defs/order-minimum-repository.defs';
import { OrderMinimumEntity } from '@/modules/order-minimum/entity/order-minimum.entity';
import { OrderMinimumMapper } from '@/modules/order-minimum/mapper/order-minimum.mapper';
import { OrderMinimumRepository } from '@/modules/order-minimum/repository/order-minimum.repository';

/**
 * Prisma storage for the category invoice minimums.
 */
@Injectable()
export class OrderMinimumPrismaRepository extends OrderMinimumRepository {
  constructor(private readonly prisma: PrismaProviderService) {
    super();
  }
  /** Loads every saved category minimum. */
  async findAll(): Promise<OrderMinimumEntity[]> {
    const result = await this.prisma.orderMinimum.findMany();
    return result.map((row) => OrderMinimumMapper.toEntity(row));
  }
  /** Inserts or replaces every category minimum. */
  async saveAll(items: readonly SaveOrderMinimumRepoInput[]): Promise<OrderMinimumEntity[]> {
    const saved = await this.prisma.$transaction(items.map((item) => this.upsertMinimum(item)));
    return saved.map((row) => OrderMinimumMapper.toEntity(row));
  }
  private upsertMinimum(item: SaveOrderMinimumRepoInput): Prisma.PrismaPromise<Prisma.OrderMinimumGetPayload<object>> {
    return this.prisma.orderMinimum.upsert({
      where: { category: item.category },
      create: {
        category: item.category,
        minimumSyp: new Prisma.Decimal(item.minimumSyp),
        minimumUsd: new Prisma.Decimal(item.minimumUsd),
      },
      update: {
        minimumSyp: new Prisma.Decimal(item.minimumSyp),
        minimumUsd: new Prisma.Decimal(item.minimumUsd),
      },
    });
  }
}
