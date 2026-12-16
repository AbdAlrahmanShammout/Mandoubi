import { Injectable } from '@nestjs/common';
import { PaymentKind, Prisma } from '@prisma/client';
import { readSortDirection } from '@/common/paging/read-sort-direction';
import { TransactionContext } from '@/common/base/transaction-context';
import { rethrowUniqueViolation, resolvePrismaClient } from '@/providers/database/prisma/prisma-client.resolver';
import { PrismaProviderService } from '@/providers/database/prisma/prisma-provider.service';
import { CreateDriverRepoInput, UpdateDriverProfileRepoInput, UpdateDriverStatusRepoInput } from '@/modules/driver/defs/driver-repository.defs';
import { DriverEntity } from '@/modules/driver/entity/driver.entity';
import { DriverMapper } from '@/modules/driver/mapper/driver.mapper';
import { buildDriverLedgerWhere } from '@/modules/driver/helpers/driver-ledger-where.helper';
import { DriverMoneySource } from '@/modules/driver/helpers/build-driver-account-activity.helper';
import { InvoiceCurrency } from '@/modules/product/enum/invoice-currency.enum';
import { formatMoney } from '@/modules/product/helpers/syp-price.helper';
import { DriverAccountSources, DriverRepository, DriverSearchInput } from '@/modules/driver/repository/driver.repository';
import { driverDetailsInclude } from '@/modules/driver/types/driver-details.include';

/**
 * Prisma storage for driver profiles.
 */
@Injectable()
export class DriverPrismaRepository extends DriverRepository {
  constructor(private readonly prisma: PrismaProviderService) {
    super();
  }
  /** Inserts one driver profile on the given transaction when one is open. */
  async create(input: CreateDriverRepoInput, context?: TransactionContext): Promise<DriverEntity> {
    const client = resolvePrismaClient(this.prisma, context);
    try {
      const result = await client.driver.create({ data: input, include: driverDetailsInclude });
      return DriverMapper.toEntity(result);
    } catch (error) {
      rethrowUniqueViolation(error);
    }
  }
  /** Loads one active driver by id. */
  async findById(id: number): Promise<DriverEntity | null> {
    const result = await this.prisma.driver.findFirst({ where: { id, deletedAt: null }, include: driverDetailsInclude });
    return result ? DriverMapper.toEntity(result) : null;
  }
  /** Loads one active driver by mobile number. */
  async findByMobileNumber(mobileNumber: string): Promise<DriverEntity | null> {
    const result = await this.prisma.driver.findFirst({
      where: { mobileNumber, deletedAt: null },
      include: driverDetailsInclude,
    });
    return result ? DriverMapper.toEntity(result) : null;
  }
  /** Searches name, mobile, and id, then returns one page. */
  async search(input: DriverSearchInput): Promise<{ readonly items: readonly DriverEntity[]; readonly total: number }> {
    const where = driverSearchWhere(input);
    const [results, total] = await this.prisma.$transaction([
      this.prisma.driver.findMany({
        where,
        include: driverDetailsInclude,
        orderBy: driverOrderBy(input),
        take: input.limit,
        skip: input.offset,
      }),
      this.prisma.driver.count({ where }),
    ]);
    return { items: results.map((result) => DriverMapper.toEntity(result)), total };
  }
  /** Loads trip counts and cash totals for the drivers on the current page. */
  async listAccountSources(driverIds: readonly number[]): Promise<DriverAccountSources> {
    if (driverIds.length === 0) {
      return { trips: [], collected: [], handedOver: [] };
    }
    const ids = [...driverIds];
    const [trips, collected, handedOver] = await Promise.all([
      this.prisma.deliveryAssignment.groupBy({ by: ['driverId'], where: { driverId: { in: ids } }, _count: { _all: true } }),
      this.prisma.payment.findMany({ where: { driverId: { in: ids }, kind: PaymentKind.DRIVER_COLLECTION }, select: { driverId: true, currency: true, amount: true } }),
      this.prisma.driverSettlement.findMany({ where: { driverId: { in: ids } }, select: { driverId: true, currency: true, amount: true } }),
    ]);
    return {
      trips: trips.map((trip) => ({ driverId: trip.driverId, tripCount: trip._count._all })),
      collected: collected.flatMap(toDriverMoney),
      handedOver: handedOver.map(toDriverMoneyRequired),
    };
  }
  /** Updates status on the given transaction and reloads the row with that client. */
  async updateStatus(input: UpdateDriverStatusRepoInput, context?: TransactionContext): Promise<DriverEntity | null> {
    const client = resolvePrismaClient(this.prisma, context);
    const updated = await client.driver.updateMany({
      where: { id: input.id, deletedAt: null },
      data: { status: input.status },
    });
    if (updated.count === 0) {
      return null;
    }
    const result = await client.driver.findFirst({
      where: { id: input.id, deletedAt: null },
      include: driverDetailsInclude,
    });
    return result ? DriverMapper.toEntity(result) : null;
  }
  /** Replaces the profile on the given transaction and reloads the row. */
  async updateProfile(input: UpdateDriverProfileRepoInput, context?: TransactionContext): Promise<DriverEntity | null> {
    const client = resolvePrismaClient(this.prisma, context);
    try {
      const updated = await client.driver.updateMany({
        where: { id: input.id, deletedAt: null },
        data: { name: input.name, mobileNumber: input.mobileNumber },
      });
      if (updated.count === 0) {
        return null;
      }
      const result = await client.driver.findFirst({ where: { id: input.id, deletedAt: null }, include: driverDetailsInclude });
      return result ? DriverMapper.toEntity(result) : null;
    } catch (error) {
      rethrowUniqueViolation(error);
    }
  }
}

const MAX_INT4 = 2147483647;

function driverOrderBy(input: DriverSearchInput): Prisma.DriverOrderByWithRelationInput[] {
  const direction = input.sortBy ? readSortDirection(input.sortDirection, 'asc') : 'asc';
  if (input.sortBy === 'mobileNumber') {
    return [{ mobileNumber: direction }, { id: 'asc' }];
  }
  if (input.sortBy === 'status') {
    return [{ status: direction }, { id: 'asc' }];
  }
  return [{ name: direction }, { id: 'asc' }];
}

function driverSearchWhere(input: DriverSearchInput): Prisma.DriverWhereInput {
  return {
    deletedAt: null,
    ...buildDriverLedgerWhere(input.ledger),
    ...(input.status ? { status: input.status } : {}),
    ...(input.search ? { OR: driverSearchTerms(input.search) } : {}),
  };
}

function driverSearchTerms(search: string): Prisma.DriverWhereInput[] {
  const terms: Prisma.DriverWhereInput[] = [
    { name: { contains: search, mode: 'insensitive' } },
    { mobileNumber: { contains: search } },
  ];
  const id = readPositiveId(search);
  if (id !== null) {
    terms.push({ id });
  }
  return terms;
}

function toDriverMoney(payment: { driverId: number | null; currency: string; amount: Prisma.Decimal }): DriverMoneySource[] {
  if (payment.driverId === null) {
    return [];
  }
  return [{ driverId: payment.driverId, currency: payment.currency as InvoiceCurrency, amount: formatMoney(payment.amount) }];
}

function toDriverMoneyRequired(row: { driverId: number; currency: string; amount: Prisma.Decimal }): DriverMoneySource {
  return { driverId: row.driverId, currency: row.currency as InvoiceCurrency, amount: formatMoney(row.amount) };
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
