import { Module } from '@nestjs/common';
import { DatabaseProviderModule } from '@/providers/database/database-provider.module';
import { OrderMinimumPrismaRepository } from '@/modules/order-minimum/repository/order-minimum-prisma.repository';
import { OrderMinimumRepository } from '@/modules/order-minimum/repository/order-minimum.repository';
import { OrderMinimumService } from '@/modules/order-minimum/order-minimum.service';

/**
 * The minimum order value. Controllers are registered by audience modules.
 */
@Module({
  imports: [DatabaseProviderModule],
  providers: [OrderMinimumService, { provide: OrderMinimumRepository, useClass: OrderMinimumPrismaRepository }],
  exports: [OrderMinimumService],
})
export class OrderMinimumModule {}
