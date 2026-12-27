import { Injectable } from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { TransactionContext } from '@/common/base/transaction-context';
import { containsPattern } from '@/common/paging/contains-pattern';
import { orderByIds } from '@/common/paging/order-by-ids';
import { readSortDirection } from '@/common/paging/read-sort-direction';
import { ConflictException } from '@/common/exceptions/conflict.exception';
import { rethrowConflict, resolvePrismaClient } from '@/providers/database/prisma/prisma-client.resolver';
import { PrismaProviderService } from '@/providers/database/prisma/prisma-provider.service';
import { CreateWarehouseRepoInput, UpdateWarehouseRepoInput } from '@/modules/warehouse/defs/warehouse-repository.defs';
import { WarehouseEntity } from '@/modules/warehouse/entity/warehouse.entity';
import { WarehouseMapper } from '@/modules/warehouse/mapper/warehouse.mapper';
import { WarehouseRepository, WarehouseSearchInput } from '@/modules/warehouse/repository/warehouse.repository';
import { warehouseDetailsInclude } from '@/modules/warehouse/types/warehouse-details.include';

/**
 * Prisma storage for warehouses.
 */
@Injectable()
export class WarehousePrismaRepository extends WarehouseRepository {
  constructor(private readonly prisma: PrismaProviderService) {
    super();
  }
  /** Inserts one warehouse on the given transaction when one is open. */
  async create(input: CreateWarehouseRepoInput, context?: TransactionContext): Promise<WarehouseEntity> {
    const client = resolvePrismaClient(this.prisma, context);
    try {
      const result = await client.warehouse.create({ data: input, include: warehouseDetailsInclude });
      return WarehouseMapper.toEntity(result, 0);
    } catch (error) {
      rethrowConflict(error, nameConflict());
    }
  }
  /** Loads one warehouse that has not been removed. */
  async findById(id: number): Promise<WarehouseEntity | null> {
    const result = await this.prisma.warehouse.findFirst({ where: { id, deletedAt: null }, include: warehouseDetailsInclude });
    if (!result) {
      return null;
    }
    const productCount = await this.countProducts([result.id]);
    return WarehouseMapper.toEntity(result, productCount.get(result.id) ?? 0);
  }
  /** Lists warehouses that have not been removed, oldest first. */
  async list(): Promise<WarehouseEntity[]> {
    const results = await this.prisma.warehouse.findMany({
      where: { deletedAt: null },
      include: warehouseDetailsInclude,
      orderBy: { id: 'asc' },
    });
    const productCount = await this.countProducts(results.map((result) => result.id));
    return results.map((result) => WarehouseMapper.toEntity(result, productCount.get(result.id) ?? 0));
  }
  /** Searches the warehouse name, then returns one page. */
  async search(input: WarehouseSearchInput): Promise<{ readonly items: readonly WarehouseEntity[]; readonly total: number }> {
    const where = warehouseSearchWhere(input);
    const total = await this.prisma.warehouse.count({ where });
    if (input.sortBy === 'productCount') {
      const ids = await this.pageIdsByProductCount(input);
      return { items: await this.loadInIdOrder(ids), total };
    }
    const direction = input.sortBy ? readSortDirection(input.sortDirection, 'asc') : 'asc';
    const results = await this.prisma.warehouse.findMany({
      where,
      include: warehouseDetailsInclude,
      orderBy: input.sortBy === 'address' ? [{ address: direction }, { id: 'asc' }] : [{ name: direction }, { id: 'asc' }],
      take: input.limit,
      skip: input.offset,
    });
    const productCount = await this.countProducts(results.map((result) => result.id));
    return { items: results.map((result) => WarehouseMapper.toEntity(result, productCount.get(result.id) ?? 0)), total };
  }
  /** Updates name or address when the warehouse is still present. */
  async update(input: UpdateWarehouseRepoInput, context?: TransactionContext): Promise<WarehouseEntity | null> {
    const client = resolvePrismaClient(this.prisma, context);
    try {
      const updated = await client.warehouse.updateMany({
        where: { id: input.id, deletedAt: null },
        data: this.changedFields(input),
      });
      if (updated.count === 0) {
        return null;
      }
      const result = await client.warehouse.findFirst({ where: { id: input.id, deletedAt: null }, include: warehouseDetailsInclude });
      if (!result) {
        return null;
      }
      const productCount = await this.countProducts([result.id]);
      return WarehouseMapper.toEntity(result, productCount.get(result.id) ?? 0);
    } catch (error) {
      rethrowConflict(error, nameConflict());
    }
  }
  /** Counts stock rows still stored in this warehouse. */
  async countStocks(warehouseId: number, context?: TransactionContext): Promise<number> {
    const client = resolvePrismaClient(this.prisma, context);
    return client.productStock.count({ where: { warehouseId } });
  }
  /** Counts invoice lines that recorded this warehouse. */
  async countInvoiceItems(warehouseId: number, context?: TransactionContext): Promise<number> {
    const client = resolvePrismaClient(this.prisma, context);
    return client.invoiceItem.count({ where: { primaryWarehouseId: warehouseId } });
  }
  /** Removes one warehouse that has not been removed. */
  async delete(id: number, context?: TransactionContext): Promise<boolean> {
    const client = resolvePrismaClient(this.prisma, context);
    const deleted = await client.warehouse.deleteMany({ where: { id, deletedAt: null } });
    return deleted.count === 1;
  }
  /**
   * Loads the requested warehouses and keeps the id order from the count query.
   */
  private async loadInIdOrder(ids: readonly number[]): Promise<WarehouseEntity[]> {
    if (ids.length === 0) {
      return [];
    }
    const results = await this.prisma.warehouse.findMany({ where: { id: { in: [...ids] } }, include: warehouseDetailsInclude });
    const productCount = await this.countProducts(ids);
    const entities = results.map((result) => WarehouseMapper.toEntity(result, productCount.get(result.id) ?? 0));
    return orderByIds(ids, entities);
  }
  /**
   * Pages warehouse ids by the number of products that have not been removed.
   */
  private async pageIdsByProductCount(input: WarehouseSearchInput): Promise<number[]> {
    const direction = readSortDirection(input.sortDirection, 'asc') === 'desc' ? Prisma.sql`DESC` : Prisma.sql`ASC`;
    const nameFilter = input.search ? Prisma.sql`AND w.name ILIKE ${containsPattern(input.search)} ESCAPE '\\'` : Prisma.empty;
    const rows = await this.prisma.$queryRaw<{ id: number }[]>(Prisma.sql`
      SELECT w.id
      FROM warehouses w
      LEFT JOIN product_stocks ps ON ps.warehouse_id = w.id
      LEFT JOIN products p ON p.id = ps.product_id AND p.deleted_at IS NULL
      WHERE w.deleted_at IS NULL
      ${nameFilter}
      GROUP BY w.id
      ORDER BY COUNT(p.id) ${direction}, w.id ASC
      LIMIT ${input.limit} OFFSET ${input.offset}
    `);
    return rows.map((row) => row.id);
  }
  /**
   * Counts products stored in each warehouse. Removed products are excluded.
   */
  private async countProducts(warehouseIds: readonly number[]): Promise<ReadonlyMap<number, number>> {
    if (warehouseIds.length === 0) {
      return new Map();
    }
    const rows = await this.prisma.productStock.groupBy({
      by: ['warehouseId'],
      where: { warehouseId: { in: [...warehouseIds] }, product: { deletedAt: null } },
      _count: { _all: true },
    });
    return new Map(rows.map((row) => [row.warehouseId, row._count._all]));
  }
  private changedFields(input: UpdateWarehouseRepoInput): Prisma.WarehouseUpdateManyMutationInput {
    return {
      ...(input.name !== undefined ? { name: input.name } : {}),
      ...(input.address !== undefined ? { address: input.address } : {}),
    };
  }
}

function warehouseSearchWhere(input: WarehouseSearchInput): Prisma.WarehouseWhereInput {
  return {
    deletedAt: null,
    ...(input.search ? { name: { contains: input.search, mode: 'insensitive' } } : {}),
  };
}

function nameConflict(): ConflictException {
  return new ConflictException({
    message: 'A warehouse with this name already exists',
    code: 'WAREHOUSE_NAME_IN_USE',
  });
}
