import { Injectable } from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { TransactionContext } from '@/common/base/transaction-context';
import { containsPattern } from '@/common/paging/contains-pattern';
import { orderByIds } from '@/common/paging/order-by-ids';
import { readSortDirection } from '@/common/paging/read-sort-direction';
import { ConflictException } from '@/common/exceptions/conflict.exception';
import { rethrowConflict, resolvePrismaClient } from '@/providers/database/prisma/prisma-client.resolver';
import { PrismaProviderService } from '@/providers/database/prisma/prisma-provider.service';
import { CreateManufacturerRepoInput, UpdateManufacturerRepoInput, UpdateManufacturerStatusRepoInput } from '@/modules/manufacturer/defs/manufacturer-repository.defs';
import { ManufacturerEntity } from '@/modules/manufacturer/entity/manufacturer.entity';
import { ManufacturerMapper } from '@/modules/manufacturer/mapper/manufacturer.mapper';
import { ManufacturerRepository, ManufacturerSearchInput } from '@/modules/manufacturer/repository/manufacturer.repository';
import { manufacturerDetailsInclude } from '@/modules/manufacturer/types/manufacturer-details.include';

function manufacturerSearchWhere(input: ManufacturerSearchInput): Prisma.ManufacturerWhereInput {
  return {
    deletedAt: null,
    ...(input.status ? { status: input.status } : {}),
    ...(input.search ? { name: { contains: input.search, mode: 'insensitive' } } : {}),
  };
}

function nameConflict(): ConflictException {
  return new ConflictException({
    message: 'A manufacturer with this name already exists',
    code: 'MANUFACTURER_NAME_IN_USE',
  });
}

/**
 * Prisma storage for manufacturers.
 */
@Injectable()
export class ManufacturerPrismaRepository extends ManufacturerRepository {
  constructor(private readonly prisma: PrismaProviderService) {
    super();
  }
  /** Inserts one manufacturer on the given transaction when one is open. */
  async create(input: CreateManufacturerRepoInput, context?: TransactionContext): Promise<ManufacturerEntity> {
    const client = resolvePrismaClient(this.prisma, context);
    try {
      const result = await client.manufacturer.create({ data: input, include: manufacturerDetailsInclude });
      return ManufacturerMapper.toEntity(result, 0);
    } catch (error) {
      rethrowConflict(error, nameConflict());
    }
  }
  /** Loads one manufacturer that has not been removed. */
  async findById(id: number): Promise<ManufacturerEntity | null> {
    const result = await this.prisma.manufacturer.findFirst({ where: { id, deletedAt: null }, include: manufacturerDetailsInclude });
    if (!result) {
      return null;
    }
    const productCount = await this.countProducts([result.id]);
    return ManufacturerMapper.toEntity(result, productCount.get(result.id) ?? 0);
  }
  /** Lists manufacturers that have not been removed, oldest first. */
  async list(): Promise<ManufacturerEntity[]> {
    const results = await this.prisma.manufacturer.findMany({
      where: { deletedAt: null },
      include: manufacturerDetailsInclude,
      orderBy: { id: 'asc' },
    });
    const productCount = await this.countProducts(results.map((result) => result.id));
    return results.map((result) => ManufacturerMapper.toEntity(result, productCount.get(result.id) ?? 0));
  }
  /** Searches the manufacturer name, then returns one page. */
  async search(input: ManufacturerSearchInput): Promise<{ readonly items: readonly ManufacturerEntity[]; readonly total: number }> {
    const where = manufacturerSearchWhere(input);
    const total = await this.prisma.manufacturer.count({ where });
    if (input.sortBy === 'productCount') {
      const ids = await this.pageIdsByProductCount(input);
      return { items: await this.loadInIdOrder(ids), total };
    }
    const direction = input.sortBy ? readSortDirection(input.sortDirection, 'asc') : 'asc';
    const results = await this.prisma.manufacturer.findMany({
      where,
      include: manufacturerDetailsInclude,
      orderBy: input.sortBy === 'status' ? [{ status: direction }, { id: 'asc' }] : [{ name: direction }, { id: 'asc' }],
      take: input.limit,
      skip: input.offset,
    });
    const productCount = await this.countProducts(results.map((result) => result.id));
    return { items: results.map((result) => ManufacturerMapper.toEntity(result, productCount.get(result.id) ?? 0)), total };
  }
  /** Updates the name when the manufacturer is still present. */
  async update(input: UpdateManufacturerRepoInput, context?: TransactionContext): Promise<ManufacturerEntity | null> {
    const client = resolvePrismaClient(this.prisma, context);
    try {
      const updated = await client.manufacturer.updateMany({
        where: { id: input.id, deletedAt: null },
        data: this.changedFields(input),
      });
      if (updated.count === 0) {
        return null;
      }
      const result = await client.manufacturer.findFirst({ where: { id: input.id, deletedAt: null }, include: manufacturerDetailsInclude });
      if (!result) {
        return null;
      }
      const productCount = await this.countProducts([result.id]);
      return ManufacturerMapper.toEntity(result, productCount.get(result.id) ?? 0);
    } catch (error) {
      rethrowConflict(error, nameConflict());
    }
  }
  /** Updates status when the manufacturer is still present. */
  async updateStatus(input: UpdateManufacturerStatusRepoInput, context?: TransactionContext): Promise<ManufacturerEntity | null> {
    const client = resolvePrismaClient(this.prisma, context);
    const updated = await client.manufacturer.updateMany({
      where: { id: input.id, deletedAt: null },
      data: { status: input.status },
    });
    if (updated.count === 0) {
      return null;
    }
    const result = await client.manufacturer.findFirst({ where: { id: input.id, deletedAt: null }, include: manufacturerDetailsInclude });
    if (!result) {
      return null;
    }
    const productCount = await this.countProducts([result.id]);
    return ManufacturerMapper.toEntity(result, productCount.get(result.id) ?? 0);
  }
  /** Counts products that still belong to this manufacturer. */
  async countLinkedProducts(manufacturerId: number, context?: TransactionContext): Promise<number> {
    const client = resolvePrismaClient(this.prisma, context);
    return client.product.count({ where: { manufacturerId } });
  }
  /** Removes one manufacturer that has not been removed. */
  async delete(id: number, context?: TransactionContext): Promise<boolean> {
    const client = resolvePrismaClient(this.prisma, context);
    const deleted = await client.manufacturer.deleteMany({ where: { id, deletedAt: null } });
    return deleted.count === 1;
  }
  /**
   * Loads the requested manufacturers and keeps the id order from the count query.
   */
  private async loadInIdOrder(ids: readonly number[]): Promise<ManufacturerEntity[]> {
    if (ids.length === 0) {
      return [];
    }
    const results = await this.prisma.manufacturer.findMany({ where: { id: { in: [...ids] } }, include: manufacturerDetailsInclude });
    const productCount = await this.countProducts(ids);
    const entities = results.map((result) => ManufacturerMapper.toEntity(result, productCount.get(result.id) ?? 0));
    return orderByIds(ids, entities);
  }
  /**
   * Pages manufacturer ids by the number of products that have not been removed.
   */
  private async pageIdsByProductCount(input: ManufacturerSearchInput): Promise<number[]> {
    const direction = readSortDirection(input.sortDirection, 'asc') === 'desc' ? Prisma.sql`DESC` : Prisma.sql`ASC`;
    const nameFilter = input.search ? Prisma.sql`AND m.name ILIKE ${containsPattern(input.search)} ESCAPE '\\'` : Prisma.empty;
    const statusFilter = input.status ? Prisma.sql`AND m.status::text = ${input.status}` : Prisma.empty;
    const rows = await this.prisma.$queryRaw<{ id: number }[]>(Prisma.sql`
      SELECT m.id
      FROM manufacturers m
      LEFT JOIN products p ON p.manufacturer_id = m.id AND p.deleted_at IS NULL
      WHERE m.deleted_at IS NULL
      ${nameFilter}
      ${statusFilter}
      GROUP BY m.id
      ORDER BY COUNT(p.id) ${direction}, m.id ASC
      LIMIT ${input.limit} OFFSET ${input.offset}
    `);
    return rows.map((row) => row.id);
  }
  /**
   * Counts products that belong to each manufacturer. Removed products are excluded.
   */
  private async countProducts(manufacturerIds: readonly number[]): Promise<ReadonlyMap<number, number>> {
    if (manufacturerIds.length === 0) {
      return new Map();
    }
    const rows = await this.prisma.product.groupBy({
      by: ['manufacturerId'],
      where: { manufacturerId: { in: [...manufacturerIds] }, deletedAt: null },
      _count: { _all: true },
    });
    return new Map(rows.map((row) => [row.manufacturerId, row._count._all]));
  }
  private changedFields(input: UpdateManufacturerRepoInput): Prisma.ManufacturerUpdateManyMutationInput {
    return { ...(input.name !== undefined ? { name: input.name } : {}) };
  }
}
