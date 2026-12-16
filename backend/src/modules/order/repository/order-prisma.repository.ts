import { Injectable } from '@nestjs/common';
import { TransactionContext } from '@/common/base/transaction-context';
import { readSortDirection } from '@/common/paging/read-sort-direction';
import { resolvePrismaClient } from '@/providers/database/prisma/prisma-client.resolver';
import { PrismaProviderService } from '@/providers/database/prisma/prisma-provider.service';
import { CreateOrderRepoInput } from '@/modules/order/defs/order-repository.defs';
import { OrderEntity } from '@/modules/order/entity/order.entity';
import { InvoiceStatus } from '@/modules/invoice/enum/invoice-status.enum';
import { deriveOrderStatus } from '@/modules/order/helpers/derive-order-status.helper';
import { matchesOrderList } from '@/modules/order/helpers/matches-order-list.helper';
import { OrderStatus } from '@/modules/order/enum/order-status.enum';
import { OrderMapper } from '@/modules/order/mapper/order.mapper';
import { OrderRepository, OrderSearchInput } from '@/modules/order/repository/order.repository';
import { orderDetailsInclude } from '@/modules/order/types/order-details.include';

/**
 * Prisma storage for parent orders.
 */
@Injectable()
export class OrderPrismaRepository extends OrderRepository {
  constructor(private readonly prisma: PrismaProviderService) {
    super();
  }
  /** Inserts one order on the given transaction when one is open. */
  async create(input: CreateOrderRepoInput, context?: TransactionContext): Promise<OrderEntity> {
    const client = resolvePrismaClient(this.prisma, context);
    const result = await client.order.create({ data: { pharmacyId: input.pharmacyId }, include: orderDetailsInclude });
    return OrderMapper.toEntity(result);
  }
  /** Loads one order with its pharmacy and invoices. */
  async findById(id: number): Promise<OrderEntity | null> {
    const result = await this.prisma.order.findUnique({ where: { id }, include: orderDetailsInclude });
    return result ? OrderMapper.toEntity(result) : null;
  }
  /** Lists every order, newest first. */
  async list(): Promise<OrderEntity[]> {
    const results = await this.prisma.order.findMany({ include: orderDetailsInclude, orderBy: [{ createdAt: 'desc' }, { id: 'desc' }] });
    return results.map((result) => OrderMapper.toEntity(result));
  }
  /** Searches the order number and pharmacy name, then returns one page. */
  async search(input: OrderSearchInput): Promise<{ readonly items: readonly OrderEntity[]; readonly total: number }> {
    const stubs = await this.prisma.order.findMany({
      where: createdRange(input.createdFrom, input.createdTo),
      select: { id: true, createdAt: true, pharmacy: { select: { name: true } }, invoices: { select: { status: true } }, assignment: { select: { id: true } } },
      orderBy: [{ createdAt: 'desc' }, { id: 'desc' }],
    });
    const matched = stubs.filter((order) => matchesOrderList({
      id: order.id,
      pharmacyName: order.pharmacy.name,
      invoiceStatuses: order.invoices.map((invoice) => invoice.status as InvoiceStatus),
      hasAssignment: order.assignment !== null,
    }, input));
    const sorted = sortMatchedOrders(matched, input);
    const page = sorted.slice(input.offset, input.offset + input.limit);
    if (page.length === 0) {
      return { items: [], total: matched.length };
    }
    const details = await this.prisma.order.findMany({
      where: { id: { in: page.map((order) => order.id) } },
      include: orderDetailsInclude,
    });
    const byId = new Map(details.map((order) => [order.id, order]));
    return {
      items: page.flatMap((order) => {
        const detail = byId.get(order.id);
        return detail ? [OrderMapper.toEntity(detail)] : [];
      }),
      total: matched.length,
    };
  }
  /** Lists the orders submitted by one pharmacy, newest first. */
  async listByPharmacyId(pharmacyId: number): Promise<OrderEntity[]> {
    const results = await this.prisma.order.findMany({ where: { pharmacyId }, include: orderDetailsInclude, orderBy: [{ createdAt: 'desc' }, { id: 'desc' }] });
    return results.map((result) => OrderMapper.toEntity(result));
  }
}

interface OrderSortRow {
  readonly id: number;
  readonly createdAt: Date;
  readonly pharmacy: { readonly name: string };
  readonly invoices: readonly { readonly status: string }[];
  readonly assignment: { readonly id: number } | null;
}

const ORDER_STATUS_RANK: Record<OrderStatus, number> = {
  PENDING: 1,
  REJECTED: 2,
  READY: 3,
  ASSIGNED: 4,
  INCOMPLETE: 5,
  COMPLETED: 6,
};

function sortMatchedOrders<T extends OrderSortRow>(rows: readonly T[], input: OrderSearchInput): T[] {
  if (!input.sortBy) {
    return [...rows];
  }
  const factor = readSortDirection(input.sortDirection, 'asc') === 'desc' ? -1 : 1;
  return [...rows].sort((left, right) => factor * compareOrders(left, right, input.sortBy) || left.id - right.id);
}

function compareOrders(left: OrderSortRow, right: OrderSortRow, sortBy: OrderSearchInput['sortBy']): number {
  if (sortBy === 'id') {
    return left.id - right.id;
  }
  if (sortBy === 'pharmacy') {
    return left.pharmacy.name.localeCompare(right.pharmacy.name, 'ar');
  }
  if (sortBy === 'createdAt') {
    return left.createdAt.getTime() - right.createdAt.getTime();
  }
  if (sortBy === 'invoiceCount') {
    return left.invoices.length - right.invoices.length;
  }
  return orderStatusRank(left) - orderStatusRank(right);
}

function orderStatusRank(order: OrderSortRow): number {
  const status = deriveOrderStatus(order.invoices.map((invoice) => invoice.status as InvoiceStatus), order.assignment !== null);
  return ORDER_STATUS_RANK[status];
}

function createdRange(createdFrom?: Date, createdTo?: Date): { createdAt?: { gte?: Date; lte?: Date } } {
  if (!createdFrom && !createdTo) {
    return {};
  }
  return {
    createdAt: {
      ...(createdFrom ? { gte: createdFrom } : {}),
      ...(createdTo ? { lte: createdTo } : {}),
    },
  };
}
