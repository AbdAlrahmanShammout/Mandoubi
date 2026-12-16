import { Injectable } from '@nestjs/common';
import { InvoiceStatus as StoredInvoiceStatus, Prisma } from '@prisma/client';
import { readSortDirection } from '@/common/paging/read-sort-direction';
import { TransactionContext } from '@/common/base/transaction-context';
import { rethrowUniqueViolation, resolvePrismaClient } from '@/providers/database/prisma/prisma-client.resolver';
import { PrismaProviderService } from '@/providers/database/prisma/prisma-provider.service';
import { CreatePharmacyRepoInput, ReviewPharmacyRepoInput, UpdatePharmacyProfileRepoInput, UpdatePharmacyStatusRepoInput } from '@/modules/pharmacy/defs/pharmacy-repository.defs';
import { PharmacyEntity } from '@/modules/pharmacy/entity/pharmacy.entity';
import { PharmacyMapper } from '@/modules/pharmacy/mapper/pharmacy.mapper';
import { buildPharmacyLedgerWhere } from '@/modules/pharmacy/helpers/pharmacy-ledger-where.helper';
import { PharmacyMoneySource, PharmacyOrderSource } from '@/modules/pharmacy/helpers/build-pharmacy-account-activity.helper';
import { InvoiceStatus } from '@/modules/invoice/enum/invoice-status.enum';
import { InvoiceCurrency } from '@/modules/product/enum/invoice-currency.enum';
import { formatMoney } from '@/modules/product/helpers/syp-price.helper';
import { PharmacyAccountSources, PharmacyRepository, PharmacySearchInput } from '@/modules/pharmacy/repository/pharmacy.repository';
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
        orderBy: pharmacyOrderBy(input),
        take: input.limit,
        skip: input.offset,
      }),
      this.prisma.pharmacy.count({ where }),
    ]);
    return { items: results.map((result) => PharmacyMapper.toEntity(result)), total };
  }
  /** Loads orders and delivered totals for the pharmacies on the current page. */
  async listAccountSources(pharmacyIds: readonly number[]): Promise<PharmacyAccountSources> {
    if (pharmacyIds.length === 0) {
      return { orders: [], charges: [], payments: [] };
    }
    const ids = [...pharmacyIds];
    const [orders, items, payments] = await Promise.all([
      this.prisma.order.findMany({
        where: { pharmacyId: { in: ids } },
        select: { pharmacyId: true, assignment: { select: { id: true } }, invoices: { select: { status: true } } },
      }),
      this.prisma.invoiceItem.findMany({
        where: { invoice: { status: { in: [...DELIVERED_INVOICE_STATUSES] }, order: { pharmacyId: { in: ids } } } },
        select: { currency: true, lineAmount: true, invoice: { select: { order: { select: { pharmacyId: true } } } } },
      }),
      this.prisma.payment.findMany({ where: { pharmacyId: { in: ids } }, select: { pharmacyId: true, currency: true, amount: true } }),
    ]);
    return { orders: orders.map(toOrderSource), charges: items.map(toChargeSource), payments: payments.map(toPaymentSource) };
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

function pharmacyOrderBy(input: PharmacySearchInput): Prisma.PharmacyOrderByWithRelationInput[] {
  const direction = input.sortBy ? readSortDirection(input.sortDirection, 'asc') : 'asc';
  if (input.sortBy === 'address') {
    return [{ governorate: { name: direction } }, { area: { name: direction } }, { addressDetail: direction }, { id: 'asc' }];
  }
  if (input.sortBy === 'mobileNumber') {
    return [{ mobileNumber: direction }, { id: 'asc' }];
  }
  if (input.sortBy === 'status') {
    return [{ status: direction }, { id: 'asc' }];
  }
  return [{ name: direction }, { id: 'asc' }];
}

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

const DELIVERED_INVOICE_STATUSES = [StoredInvoiceStatus.DELIVERED_PAID, StoredInvoiceStatus.DELIVERED_UNPAID] as const;

function toOrderSource(order: { pharmacyId: number; assignment: { id: number } | null; invoices: readonly { status: StoredInvoiceStatus }[] }): PharmacyOrderSource {
  return {
    pharmacyId: order.pharmacyId,
    hasAssignment: order.assignment !== null,
    invoiceStatuses: order.invoices.map((invoice) => invoice.status as InvoiceStatus),
  };
}

function toChargeSource(item: { currency: string; lineAmount: Prisma.Decimal; invoice: { order: { pharmacyId: number } } }): PharmacyMoneySource {
  return { pharmacyId: item.invoice.order.pharmacyId, currency: item.currency as InvoiceCurrency, amount: formatMoney(item.lineAmount) };
}

function toPaymentSource(payment: { pharmacyId: number; currency: string; amount: Prisma.Decimal }): PharmacyMoneySource {
  return { pharmacyId: payment.pharmacyId, currency: payment.currency as InvoiceCurrency, amount: formatMoney(payment.amount) };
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
