import { Injectable } from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { ConflictException } from '@/common/exceptions/conflict.exception';
import { rethrowConflict } from '@/providers/database/prisma/prisma-client.resolver';
import { PrismaProviderService } from '@/providers/database/prisma/prisma-provider.service';
import { AreaEntity } from '@/modules/location/entity/area.entity';
import { AreaRepository } from '@/modules/location/repository/area.repository';

function nameConflict(): ConflictException {
  return new ConflictException({
    message: 'An area with this name already exists in the governorate',
    code: 'AREA_NAME_IN_USE',
  });
}

/**
 * Prisma storage for districts.
 */
@Injectable()
export class AreaPrismaRepository extends AreaRepository {
  constructor(private readonly prisma: PrismaProviderService) {
    super();
  }
  /** Inserts one district under a governorate. */
  async create(input: { readonly governorateId: number; readonly name: string }): Promise<AreaEntity> {
    try {
      const result = await this.prisma.area.create({ data: input, include: areaInclude });
      return toEntity(result, 0);
    } catch (error) {
      rethrowConflict(error, nameConflict());
    }
  }
  /** Loads one district, or null when it is missing. */
  async findById(id: number): Promise<AreaEntity | null> {
    const result = await this.prisma.area.findUnique({ where: { id }, include: areaInclude });
    if (!result) {
      return null;
    }
    const pharmacyCount = await this.countPharmacies(id);
    return toEntity(result, pharmacyCount);
  }
  /** Lists every district, optionally limited to one governorate. */
  async list(governorateId?: number): Promise<AreaEntity[]> {
    const results = await this.prisma.area.findMany({
      where: governorateId === undefined ? undefined : { governorateId },
      include: areaInclude,
      orderBy: [{ governorate: { name: 'asc' } }, { name: 'asc' }],
    });
    const counts = await this.pharmacyCounts(results.map((result) => result.id));
    return results.map((result) => toEntity(result, counts.get(result.id) ?? 0));
  }
  /** Renames a district. */
  async rename(input: { readonly id: number; readonly name: string }): Promise<AreaEntity | null> {
    try {
      const updated = await this.prisma.area.update({ where: { id: input.id }, data: { name: input.name }, include: areaInclude });
      const pharmacyCount = await this.countPharmacies(input.id);
      return toEntity(updated, pharmacyCount);
    } catch (error) {
      if (error instanceof Prisma.PrismaClientKnownRequestError && error.code === 'P2025') {
        return null;
      }
      rethrowConflict(error, nameConflict());
    }
  }
  /** Counts pharmacies that still point at the district, including removed profiles. */
  async countPharmacies(id: number): Promise<number> {
    return this.prisma.pharmacy.count({ where: { areaId: id } });
  }
  /** Moves every pharmacy on this district onto the replacement, then deletes the district. */
  async replaceAndDelete(input: { readonly id: number; readonly replacementAreaId: number; readonly replacementGovernorateId: number }): Promise<void> {
    await this.prisma.$transaction(async (tx) => {
      await tx.pharmacy.updateMany({
        where: { areaId: input.id },
        data: { areaId: input.replacementAreaId, governorateId: input.replacementGovernorateId },
      });
      await tx.area.delete({ where: { id: input.id } });
    });
  }
  /** Deletes a district that no pharmacy references. */
  async delete(id: number): Promise<void> {
    await this.prisma.area.delete({ where: { id } });
  }
  private async pharmacyCounts(ids: readonly number[]): Promise<Map<number, number>> {
    if (ids.length === 0) {
      return new Map();
    }
    const grouped = await this.prisma.pharmacy.groupBy({
      by: ['areaId'],
      where: { areaId: { in: [...ids] } },
      _count: { _all: true },
    });
    return new Map(grouped.map((row) => [row.areaId, row._count._all]));
  }
}

const areaInclude = { governorate: true } satisfies Prisma.AreaInclude;

type AreaRow = Prisma.AreaGetPayload<{ include: typeof areaInclude }>;

function toEntity(row: AreaRow, pharmacyCount: number): AreaEntity {
  return new AreaEntity({
    id: row.id,
    name: row.name,
    governorateId: row.governorateId,
    governorateName: row.governorate.name,
    pharmacyCount,
    createdAt: row.createdAt,
    updatedAt: row.updatedAt,
  });
}
