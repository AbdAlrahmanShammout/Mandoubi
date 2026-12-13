import { Injectable } from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { ConflictException } from '@/common/exceptions/conflict.exception';
import { rethrowConflict } from '@/providers/database/prisma/prisma-client.resolver';
import { PrismaProviderService } from '@/providers/database/prisma/prisma-provider.service';
import { GovernorateEntity } from '@/modules/location/entity/governorate.entity';
import { GovernorateRepository } from '@/modules/location/repository/governorate.repository';

function nameConflict(): ConflictException {
  return new ConflictException({
    message: 'A governorate with this name already exists',
    code: 'GOVERNORATE_NAME_IN_USE',
  });
}

/**
 * Prisma storage for governorates.
 */
@Injectable()
export class GovernoratePrismaRepository extends GovernorateRepository {
  constructor(private readonly prisma: PrismaProviderService) {
    super();
  }
  /** Inserts one governorate. */
  async create(name: string): Promise<GovernorateEntity> {
    try {
      const result = await this.prisma.governorate.create({ data: { name } });
      return toEntity(result, 0);
    } catch (error) {
      rethrowConflict(error, nameConflict());
    }
  }
  /** Loads one governorate, or null when it is missing. */
  async findById(id: number): Promise<GovernorateEntity | null> {
    const result = await this.prisma.governorate.findUnique({ where: { id } });
    if (!result) {
      return null;
    }
    return toEntity(result, await this.countPharmacies(id));
  }
  /** Lists every governorate ordered by name. */
  async list(): Promise<GovernorateEntity[]> {
    const results = await this.prisma.governorate.findMany({ orderBy: { name: 'asc' } });
    const counts = await this.pharmacyCounts(results.map((result) => result.id));
    return results.map((result) => toEntity(result, counts.get(result.id) ?? 0));
  }
  /** Renames a governorate. */
  async rename(input: { readonly id: number; readonly name: string }): Promise<GovernorateEntity | null> {
    try {
      const updated = await this.prisma.governorate.update({ where: { id: input.id }, data: { name: input.name } });
      return toEntity(updated, await this.countPharmacies(input.id));
    } catch (error) {
      if (error instanceof Prisma.PrismaClientKnownRequestError && error.code === 'P2025') {
        return null;
      }
      rethrowConflict(error, nameConflict());
    }
  }
  /** Counts pharmacies that still point at the governorate, including removed profiles. */
  async countPharmacies(id: number): Promise<number> {
    return this.prisma.pharmacy.count({ where: { governorateId: id } });
  }
  /** Moves pharmacies onto the replacement area, deletes the old districts, then deletes the governorate. */
  async replaceAndDelete(input: { readonly id: number; readonly replacementGovernorateId: number; readonly replacementAreaId: number }): Promise<void> {
    await this.prisma.$transaction(async (tx) => {
      await tx.pharmacy.updateMany({
        where: { governorateId: input.id },
        data: { governorateId: input.replacementGovernorateId, areaId: input.replacementAreaId },
      });
      await tx.area.deleteMany({ where: { governorateId: input.id } });
      await tx.governorate.delete({ where: { id: input.id } });
    });
  }
  /** Deletes a governorate and its districts when no pharmacy references it. */
  async deleteWithAreas(id: number): Promise<void> {
    await this.prisma.$transaction(async (tx) => {
      await tx.area.deleteMany({ where: { governorateId: id } });
      await tx.governorate.delete({ where: { id } });
    });
  }
  private async pharmacyCounts(ids: readonly number[]): Promise<Map<number, number>> {
    if (ids.length === 0) {
      return new Map();
    }
    const grouped = await this.prisma.pharmacy.groupBy({
      by: ['governorateId'],
      where: { governorateId: { in: [...ids] } },
      _count: { _all: true },
    });
    return new Map(grouped.map((row) => [row.governorateId, row._count._all]));
  }
}

function toEntity(row: { id: number; name: string; createdAt: Date; updatedAt: Date }, pharmacyCount: number): GovernorateEntity {
  return new GovernorateEntity({
    id: row.id,
    name: row.name,
    pharmacyCount,
    createdAt: row.createdAt,
    updatedAt: row.updatedAt,
  });
}
