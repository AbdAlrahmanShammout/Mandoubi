import { Injectable } from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { TransactionContext } from '@/common/base/transaction-context';
import { rethrowUniqueViolation, resolvePrismaClient } from '@/providers/database/prisma/prisma-client.resolver';
import { PrismaProviderService } from '@/providers/database/prisma/prisma-provider.service';
import { CreatePharmacyRepoInput, ReviewPharmacyRepoInput, UpdatePharmacyProfileRepoInput, UpdatePharmacyStatusRepoInput } from '@/modules/pharmacy/defs/pharmacy-repository.defs';
import { PharmacyEntity } from '@/modules/pharmacy/entity/pharmacy.entity';
import { PharmacyMapper } from '@/modules/pharmacy/mapper/pharmacy.mapper';
import { buildPharmacyLedgerWhere } from '@/modules/pharmacy/helpers/pharmacy-ledger-where.helper';
import { PharmacyRepository, PharmacySearchInput } from '@/modules/pharmacy/repository/pharmacy.repository';
import { pharmacyDetailsInclude } from '@/modules/pharmacy/types/pharmacy-details.include';

/**
 * Prisma storage for pharmacy profiles.
 */
@Injectable()
export class PharmacyPrismaRepository extends PharmacyRepository {
  constructor(private readonly prisma: PrismaProviderService) {
    super();
  }
  /** Inserts one pharmacy profile on the given transaction when one is open. */
  async create(input: CreatePharmacyRepoInput, context?: TransactionContext): Promise<PharmacyEntity> {
    const client = resolvePrismaClient(this.prisma, context);
    try {
      const result = await client.pharmacy.create({ data: input, include: pharmacyDetailsInclude });
      return PharmacyMapper.toEntity(result);
    } catch (error) {
      rethrowUniqueViolation(error);
    }
  }
  /** Loads one active pharmacy by id. */
  async findById(id: number): Promise<PharmacyEntity | null> {
    const result = await this.prisma.pharmacy.findFirst({ where: { id, deletedAt: null }, include: pharmacyDetailsInclude });
    return result ? PharmacyMapper.toEntity(result) : null;
  }
  /** Loads one active pharmacy by mobile number. */
  async findByMobileNumber(mobileNumber: string): Promise<PharmacyEntity | null> {
    const result = await this.prisma.pharmacy.findFirst({
      where: { mobileNumber, deletedAt: null },
      include: pharmacyDetailsInclude,
    });
    return result ? PharmacyMapper.toEntity(result) : null;
  }
  /** Searches name, holder, mobile, address, and id, then returns one page. */
  async search(input: PharmacySearchInput): Promise<{ readonly items: readonly PharmacyEntity[]; readonly total: number }> {
    const where = pharmacySearchWhere(input);
    const [results, total] = await this.prisma.$transaction([
      this.prisma.pharmacy.findMany({
        where,
        include: pharmacyDetailsInclude,
        orderBy: [{ name: 'asc' }, { id: 'asc' }],
        take: input.limit,
        skip: input.offset,
      }),
      this.prisma.pharmacy.count({ where }),
    ]);
    return { items: results.map((result) => PharmacyMapper.toEntity(result)), total };
  }
  /** Updates status on the given transaction and reloads the row with that client. */
  async updateStatus(input: UpdatePharmacyStatusRepoInput, context?: TransactionContext): Promise<PharmacyEntity | null> {
    return this.writeAndReload(input.id, { status: input.status }, context);
  }
  /** Stores an approval or rejection and reloads the row. */
  async applyReview(input: ReviewPharmacyRepoInput, context?: TransactionContext): Promise<PharmacyEntity | null> {
    return this.writeAndReload(input.id, { status: input.status, rejectionReason: input.rejectionReason }, context);
  }
  /** Replaces the profile and reloads the row. A duplicate mobile number becomes a conflict. */
  async updateProfile(input: UpdatePharmacyProfileRepoInput, context?: TransactionContext): Promise<PharmacyEntity | null> {
    try {
      return await this.writeAndReload(input.id, {
        name: input.name,
        licenseHolderName: input.licenseHolderName,
        mobileNumber: input.mobileNumber,
        governorateId: input.governorateId,
        areaId: input.areaId,
        addressDetail: input.addressDetail,
      }, context);
    } catch (error) {
      rethrowUniqueViolation(error);
    }
  }
  private async writeAndReload(
    id: number,
    data: Prisma.PharmacyUncheckedUpdateManyInput,
    context?: TransactionContext,
  ): Promise<PharmacyEntity | null> {
    const client = resolvePrismaClient(this.prisma, context);
    const updated = await client.pharmacy.updateMany({ where: { id, deletedAt: null }, data });
    if (updated.count === 0) {
      return null;
    }
    const result = await client.pharmacy.findFirst({ where: { id, deletedAt: null }, include: pharmacyDetailsInclude });
    return result ? PharmacyMapper.toEntity(result) : null;
  }
}

const MAX_INT4 = 2147483647;

function pharmacySearchWhere(input: PharmacySearchInput): Prisma.PharmacyWhereInput {
  return {
    deletedAt: null,
    ...buildPharmacyLedgerWhere(input.ledger),
    ...(input.status ? { status: input.status } : {}),
    ...(input.search ? { OR: pharmacySearchTerms(input.search) } : {}),
  };
}

function pharmacySearchTerms(search: string): Prisma.PharmacyWhereInput[] {
  const terms: Prisma.PharmacyWhereInput[] = [
    { name: { contains: search, mode: 'insensitive' } },
    { licenseHolderName: { contains: search, mode: 'insensitive' } },
    { mobileNumber: { contains: search } },
    { addressDetail: { contains: search, mode: 'insensitive' } },
    { governorate: { name: { contains: search, mode: 'insensitive' } } },
    { area: { name: { contains: search, mode: 'insensitive' } } },
  ];
  const id = readPositiveId(search);
  if (id !== null) {
    terms.push({ id });
  }
  return terms;
}

function readPositiveId(search: string): number | null {
  if (!/^[1-9]\d{0,8}$/.test(search)) {
    return null;
  }
  const id = Number(search);
  if (!Number.isSafeInteger(id) || id > MAX_INT4) {
    return null;
  }
  return id;
}
