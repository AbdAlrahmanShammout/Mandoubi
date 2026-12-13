import { Injectable } from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { PrismaProviderService } from '@/providers/database/prisma/prisma-provider.service';
import { ORDER_MINIMUM_ID } from '@/modules/order-minimum/constants/order-minimum-id.constant';
import { OrderMinimumEntity } from '@/modules/order-minimum/entity/order-minimum.entity';
import { OrderMinimumMapper } from '@/modules/order-minimum/mapper/order-minimum.mapper';
import { OrderMinimumRepository } from '@/modules/order-minimum/repository/order-minimum.repository';

/**
 * Prisma storage for the single order minimum.
 */
@Injectable()
export class OrderMinimumPrismaRepository extends OrderMinimumRepository {
  constructor(private readonly prisma: PrismaProviderService) {
    super();
  }
  /** Loads the single minimum row. */
  async findCurrent(): Promise<OrderMinimumEntity | null> {
    const result = await this.prisma.orderMinimum.findUnique({ where: { id: ORDER_MINIMUM_ID } });
    return result ? OrderMinimumMapper.toEntity(result) : null;
  }
  /** Inserts or replaces the single minimum row. */
  async save(input: { readonly minimumSyp: string; readonly minimumUsd: string }): Promise<OrderMinimumEntity> {
    const result = await this.prisma.orderMinimum.upsert({
      where: { id: ORDER_MINIMUM_ID },
      create: {
        id: ORDER_MINIMUM_ID,
        minimumSyp: new Prisma.Decimal(input.minimumSyp),
        minimumUsd: new Prisma.Decimal(input.minimumUsd),
      },
      update: {
        minimumSyp: new Prisma.Decimal(input.minimumSyp),
        minimumUsd: new Prisma.Decimal(input.minimumUsd),
      },
    });
    return OrderMinimumMapper.toEntity(result);
  }
}
