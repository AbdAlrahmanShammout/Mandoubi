import { Module } from '@nestjs/common';
import { InvoiceModule } from '@/modules/invoice/invoice.module';
import { NotificationModule } from '@/modules/notification/notification.module';
import { OrderMinimumModule } from '@/modules/order-minimum/order-minimum.module';
import { OrderPrismaRepository } from '@/modules/order/repository/order-prisma.repository';
import { OrderRepository } from '@/modules/order/repository/order.repository';
import { OrderService } from '@/modules/order/order.service';
import { ProductModule } from '@/modules/product/product.module';
import { DatabaseProviderModule } from '@/providers/database/database-provider.module';

/**
 * Parent orders. Controllers are registered by audience modules.
 */
@Module({
  imports: [DatabaseProviderModule, InvoiceModule, NotificationModule, OrderMinimumModule, ProductModule],
  providers: [OrderService, { provide: OrderRepository, useClass: OrderPrismaRepository }],
  exports: [OrderService],
})
export class OrderModule {}
