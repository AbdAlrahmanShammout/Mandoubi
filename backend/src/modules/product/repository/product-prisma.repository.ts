import { Injectable } from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { TransactionContext } from '@/common/base/transaction-context';
import { containsPattern } from '@/common/paging/contains-pattern';
import { orderByIds } from '@/common/paging/order-by-ids';
import { readSortDirection } from '@/common/paging/read-sort-direction';
import { ConflictException } from '@/common/exceptions/conflict.exception';
import { rethrowConflict, resolvePrismaClient } from '@/providers/database/prisma/prisma-client.resolver';
import { PrismaProviderService } from '@/providers/database/prisma/prisma-provider.service';
import { CreateProductRepoInput, UpdateProductRepoInput } from '@/modules/product/defs/product-repository.defs';
import { ProductEntity } from '@/modules/product/entity/product.entity';
import { ProductMapper } from '@/modules/product/mapper/product.mapper';
import { PharmacyCatalogSearchInput, ProductRepository, ProductSearchInput } from '@/modules/product/repository/product.repository';
import { ProductStatus } from '@/modules/product/enum/product-status.enum';
import { calculateSypPrice } from '@/modules/product/helpers/syp-price.helper';
import { productDetailsInclude } from '@/modules/product/types/product-details.include';

/**
 * Prisma storage for products.
 */
@Injectable()
export class ProductPrismaRepository extends ProductRepository {
  constructor(private readonly prisma: PrismaProviderService) {
    super();
  }
  /** Inserts one product and its stock rows together. */
  async create(input: CreateProductRepoInput, context?: TransactionContext): Promise<ProductEntity> {
    const client = resolvePrismaClient(this.prisma, context);
    try {
      const result = await client.product.create({
        data: {
          name: input.name,
          barcode: input.barcode,
          manufacturerId: input.manufacturerId,
          activeIngredient: input.activeIngredient,
          description: input.description,
          imageUrl: input.imageUrl,
          minimumOrderQuantity: input.minimumOrderQuantity,
          maximumOrderQuantity: input.maximumOrderQuantity,
          lowQuantityThreshold: input.lowQuantityThreshold,
          pharmacyPriceUsd: toMoneyColumn(input.pharmacyPriceUsd),
          pharmacyPriceSyp: toMoneyColumn(input.pharmacyPriceSyp),
          consumerPriceUsd: toMoneyColumn(input.consumerPriceUsd),
          consumerPriceSyp: toMoneyColumn(input.consumerPriceSyp),
          calculateSypFromRate: input.calculateSypFromRate,
          invoiceCurrency: input.invoiceCurrency,
          category: input.category,
          offerActive: input.offerActive,
          offerPaidUnits: input.offerPaidUnits,
          offerFreeUnits: input.offerFreeUnits,
          offerStartsAt: input.offerStartsAt,
          offerEndsAt: input.offerEndsAt,
          availability: input.availability,
          status: input.status,
          stocks: {
            create: input.stocks.map((stock) => ({
              warehouseId: stock.warehouseId,
              quantity: stock.quantity,
              isPrimary: stock.isPrimary,
            })),
          },
        },
        include: productDetailsInclude,
      });
      return ProductMapper.toEntity(result);
    } catch (error) {
      rethrowConflict(error, conflictForProduct(error));
    }
  }
  /** Loads one product that has not been removed. */
  async findById(id: number): Promise<ProductEntity | null> {
    const result = await this.prisma.product.findFirst({ where: { id, deletedAt: null }, include: productDetailsInclude });
    return result ? ProductMapper.toEntity(result) : null;
  }
  /** Loads one product by barcode. Empty barcodes are ignored because several products may have none. */
  async findByBarcode(barcode: string): Promise<ProductEntity | null> {
    if (barcode.length === 0) {
      return null;
    }
    const result = await this.prisma.product.findFirst({ where: { barcode, deletedAt: null }, include: productDetailsInclude });
    return result ? ProductMapper.toEntity(result) : null;
  }
  /** Lists products that have not been removed, oldest first. */
  async list(): Promise<ProductEntity[]> {
    const results = await this.prisma.product.findMany({
      where: { deletedAt: null },
      include: productDetailsInclude,
      orderBy: { id: 'asc' },
    });
    return results.map((result) => ProductMapper.toEntity(result));
  }
  /** Searches name, barcode, and active ingredient, then returns one page. */
  async search(input: ProductSearchInput): Promise<{ readonly items: readonly ProductEntity[]; readonly total: number }> {
    const where = await this.narrowByAvailableQuantity(productSearchWhere(input), input.availableAbove);
    const orderBy = productOrderBy(input);
    if (!orderBy) {
      return this.searchByExpression(input, where);
    }
    const [results, total] = await this.prisma.$transaction([
      this.prisma.product.findMany({
        where,
        include: productDetailsInclude,
        orderBy,
        take: input.limit,
        skip: input.offset,
      }),
      this.prisma.product.count({ where }),
    ]);
    return { items: results.map((result) => ProductMapper.toEntity(result)), total };
  }
  /**
   * Limits the page to products whose primary-warehouse quantity, after reservations, is above the threshold.
   */
  private async narrowByAvailableQuantity(where: Prisma.ProductWhereInput, availableAbove?: number): Promise<Prisma.ProductWhereInput> {
    if (availableAbove === undefined) {
      return where;
    }
    const rows = await this.prisma.$queryRaw<{ id: number }[]>(Prisma.sql`
      SELECT p.id
      FROM products p
      INNER JOIN product_stocks ps ON ps.product_id = p.id AND ps.is_primary = true
      WHERE p.deleted_at IS NULL
      AND (ps.quantity - ps.reserved_quantity) > ${availableAbove}
    `);
    return { AND: [where, { id: { in: rows.map((row) => row.id) } }] };
  }
  /** Searches name and barcode, keeps active products with stock, and sorts by name before paging. */
  async searchCatalog(input: PharmacyCatalogSearchInput): Promise<{ readonly items: readonly ProductEntity[]; readonly total: number }> {
    const where = await this.narrowByAvailableQuantity(pharmacyCatalogWhere(input), 0);
    const [results, total] = await this.prisma.$transaction([
      this.prisma.product.findMany({
        where,
        include: productDetailsInclude,
        orderBy: [{ name: 'asc' }, { id: 'asc' }],
        take: input.limit,
        skip: input.offset,
      }),
      this.prisma.product.count({ where }),
    ]);
    return { items: results.map((result) => ProductMapper.toEntity(result)), total };
  }
  /** Loads the requested products that have not been removed. */
  async listByIds(ids: readonly number[]): Promise<ProductEntity[]> {
    const results = await this.prisma.product.findMany({
      where: { id: { in: [...ids] }, deletedAt: null },
      include: productDetailsInclude,
    });
    return results.map((result) => ProductMapper.toEntity(result));
  }
  /** Updates product fields when the product is still present. */
  async update(input: UpdateProductRepoInput, context?: TransactionContext): Promise<ProductEntity | null> {
    const client = resolvePrismaClient(this.prisma, context);
    try {
      const updated = await client.product.updateMany({
        where: { id: input.id, deletedAt: null },
        data: {
          ...(input.name !== undefined ? { name: input.name } : {}),
          ...(input.barcode !== undefined ? { barcode: input.barcode } : {}),
          ...(input.manufacturerId !== undefined ? { manufacturerId: input.manufacturerId } : {}),
          ...(input.activeIngredient !== undefined ? { activeIngredient: input.activeIngredient } : {}),
          ...(input.description !== undefined ? { description: input.description } : {}),
          ...(input.imageUrl !== undefined ? { imageUrl: input.imageUrl } : {}),
          ...(input.minimumOrderQuantity !== undefined ? { minimumOrderQuantity: input.minimumOrderQuantity } : {}),
          ...(input.maximumOrderQuantity !== undefined ? { maximumOrderQuantity: input.maximumOrderQuantity } : {}),
          ...(input.lowQuantityThreshold !== undefined ? { lowQuantityThreshold: input.lowQuantityThreshold } : {}),
          ...priceColumns(input),
          ...(input.availability !== undefined ? { availability: input.availability } : {}),
          ...(input.status !== undefined ? { status: input.status } : {}),
        },
      });
      if (updated.count === 0) {
        return null;
      }
      const result = await client.product.findFirst({ where: { id: input.id, deletedAt: null }, include: productDetailsInclude });
      return result ? ProductMapper.toEntity(result) : null;
    } catch (error) {
      rethrowConflict(error, conflictForProduct(error));
    }
  }
  /**
   * Pages products by a value that is not a single stored column.
   */
  private async searchByExpression(input: ProductSearchInput, where: Prisma.ProductWhereInput): Promise<{ readonly items: readonly ProductEntity[]; readonly total: number }> {
    const direction = readSortDirection(input.sortDirection, 'asc') === 'desc' ? Prisma.sql`DESC` : Prisma.sql`ASC`;
    const [rows, total] = await Promise.all([
      this.prisma.$queryRaw<{ id: number }[]>(Prisma.sql`
        SELECT p.id
        FROM products p
        LEFT JOIN product_stocks ps ON ps.product_id = p.id AND ps.is_primary = true
        LEFT JOIN warehouses w ON w.id = ps.warehouse_id
        WHERE ${productFilterSql(input)}
        ORDER BY ${productSortExpression(input.sortBy, direction)}
        LIMIT ${input.limit} OFFSET ${input.offset}
      `),
      this.prisma.product.count({ where }),
    ]);
    const ids = rows.map((row) => row.id);
    if (ids.length === 0) {
      return { items: [], total };
    }
    const results = await this.prisma.product.findMany({ where: { id: { in: ids } }, include: productDetailsInclude });
    return { items: orderByIds(ids, results).map((result) => ProductMapper.toEntity(result)), total };
  }
  /** Counts invoice lines that still point at this product. */
  async countInvoiceItems(productId: number, context?: TransactionContext): Promise<number> {
    const client = resolvePrismaClient(this.prisma, context);
    return client.invoiceItem.count({ where: { productId } });
  }
  /** Removes one product that has not been removed. */
  async delete(id: number, context?: TransactionContext): Promise<boolean> {
    const client = resolvePrismaClient(this.prisma, context);
    const deleted = await client.product.deleteMany({ where: { id, deletedAt: null } });
    return deleted.count === 1;
  }
  /** Rewrites Syrian-pound prices from the dollar prices and the supplied rate. */
  async recalculateSypPrices(usdToSyp: string, context?: TransactionContext): Promise<void> {
    const client = resolvePrismaClient(this.prisma, context);
    const products = await client.product.findMany({
      where: { deletedAt: null, calculateSypFromRate: true },
      select: { id: true, pharmacyPriceUsd: true, consumerPriceUsd: true },
    });
    for (const product of products) {
      if (product.pharmacyPriceUsd === null || product.consumerPriceUsd === null) {
        continue;
      }
      await client.product.update({
        where: { id: product.id },
        data: {
          pharmacyPriceSyp: new Prisma.Decimal(calculateSypPrice(product.pharmacyPriceUsd.toString(), usdToSyp)),
          consumerPriceSyp: new Prisma.Decimal(calculateSypPrice(product.consumerPriceUsd.toString(), usdToSyp)),
        },
      });
    }
  }
}

function toMoneyColumn(value: string | null): Prisma.Decimal | null {
  return value === null ? null : new Prisma.Decimal(value);
}

function priceColumns(input: UpdateProductRepoInput): Prisma.ProductUpdateManyMutationInput {
  return {
    ...(input.pharmacyPriceUsd !== undefined ? { pharmacyPriceUsd: toMoneyColumn(input.pharmacyPriceUsd) } : {}),
    ...(input.pharmacyPriceSyp !== undefined ? { pharmacyPriceSyp: toMoneyColumn(input.pharmacyPriceSyp) } : {}),
    ...(input.consumerPriceUsd !== undefined ? { consumerPriceUsd: toMoneyColumn(input.consumerPriceUsd) } : {}),
    ...(input.consumerPriceSyp !== undefined ? { consumerPriceSyp: toMoneyColumn(input.consumerPriceSyp) } : {}),
    ...(input.calculateSypFromRate !== undefined ? { calculateSypFromRate: input.calculateSypFromRate } : {}),
    ...(input.invoiceCurrency !== undefined ? { invoiceCurrency: input.invoiceCurrency } : {}),
    ...(input.category !== undefined ? { category: input.category } : {}),
    ...(input.offerActive !== undefined ? { offerActive: input.offerActive } : {}),
    ...(input.offerPaidUnits !== undefined ? { offerPaidUnits: input.offerPaidUnits } : {}),
    ...(input.offerFreeUnits !== undefined ? { offerFreeUnits: input.offerFreeUnits } : {}),
    ...(input.offerStartsAt !== undefined ? { offerStartsAt: input.offerStartsAt } : {}),
    ...(input.offerEndsAt !== undefined ? { offerEndsAt: input.offerEndsAt } : {}),
  };
}

function conflictForProduct(error: unknown): ConflictException {
  const target = error instanceof Prisma.PrismaClientKnownRequestError ? uniqueTarget(error) : '';
  if (target.includes('warehouse')) {
    return new ConflictException({
      message: 'A product cannot be linked to the same warehouse twice',
      code: 'WAREHOUSE_LINK_DUPLICATED',
    });
  }
  return new ConflictException({
    message: 'A product with this barcode already exists',
    code: 'BARCODE_IN_USE',
  });
}

function pharmacyCatalogWhere(input: PharmacyCatalogSearchInput): Prisma.ProductWhereInput {
  return {
    deletedAt: null,
    status: ProductStatus.ACTIVE,
    ...(input.category ? { category: input.category } : {}),
    ...(input.search
      ? {
          OR: [
            { name: { contains: input.search, mode: 'insensitive' } },
            { barcode: { contains: input.search, mode: 'insensitive' } },
          ],
        }
      : {}),
  };
}

function productOrderBy(input: ProductSearchInput): Prisma.ProductOrderByWithRelationInput[] | null {
  const direction = readSortDirection(input.sortDirection, 'asc');
  if (input.sortBy === 'name') {
    return [{ name: direction }, { id: 'asc' }];
  }
  if (input.sortBy === 'barcode') {
    return [{ barcode: direction }, { id: 'asc' }];
  }
  if (input.sortBy === 'manufacturer') {
    return [{ manufacturer: { name: direction } }, { id: 'asc' }];
  }
  if (input.sortBy === 'category') {
    return [{ category: direction }, { id: 'asc' }];
  }
  if (input.sortBy === 'availability') {
    return [{ availability: direction }, { id: 'asc' }];
  }
  if (input.sortBy === 'status') {
    return [{ status: direction }, { id: 'asc' }];
  }
  if (input.sortBy === 'offer') {
    return [{ offerActive: direction }, { id: 'asc' }];
  }
  if (input.sortBy === 'pharmacyPrice' || input.sortBy === 'warehouse' || input.sortBy === 'availableQuantity') {
    return null;
  }
  return [{ updatedAt: 'desc' }, { id: 'desc' }];
}

function productSortExpression(sortBy: ProductSearchInput['sortBy'], direction: Prisma.Sql): Prisma.Sql {
  if (sortBy === 'pharmacyPrice') {
    return Prisma.sql`CASE WHEN p.invoice_currency::text = 'USD' THEN p.pharmacy_price_usd ELSE p.pharmacy_price_syp END ${direction} NULLS LAST, p.id ASC`;
  }
  if (sortBy === 'warehouse') {
    return Prisma.sql`w.name ${direction} NULLS LAST, p.id ASC`;
  }
  return Prisma.sql`COALESCE(ps.quantity - ps.reserved_quantity, 0) ${direction}, p.id ASC`;
}

function productFilterSql(input: ProductSearchInput): Prisma.Sql {
  const filters = [Prisma.sql`p.deleted_at IS NULL`];
  if (input.category) {
    filters.push(Prisma.sql`p.category::text = ${input.category}`);
  }
  if (input.availability) {
    filters.push(Prisma.sql`p.availability::text = ${input.availability}`);
  }
  if (input.status) {
    filters.push(Prisma.sql`p.status::text = ${input.status}`);
  }
  if (input.manufacturerId) {
    filters.push(Prisma.sql`p.manufacturer_id = ${input.manufacturerId}`);
  }
  if (input.primaryWarehouseId) {
    filters.push(Prisma.sql`ps.warehouse_id = ${input.primaryWarehouseId}`);
  }
  if (input.availableAbove !== undefined) {
    filters.push(Prisma.sql`(ps.quantity - ps.reserved_quantity) > ${input.availableAbove}`);
  }
  if (input.offer === 'ACTIVE') {
    filters.push(Prisma.sql`p.offer_active = true`);
  }
  if (input.offer === 'NONE') {
    filters.push(Prisma.sql`p.offer_active = false`);
  }
  if (input.search) {
    const pattern = containsPattern(input.search);
    filters.push(Prisma.sql`(p.name ILIKE ${pattern} ESCAPE '\\' OR p.barcode ILIKE ${pattern} ESCAPE '\\' OR p.active_ingredient ILIKE ${pattern} ESCAPE '\\' OR p.description ILIKE ${pattern} ESCAPE '\\')`);
  }
  return Prisma.join(filters, ' AND ');
}

function productSearchWhere(input: ProductSearchInput): Prisma.ProductWhereInput {
  return {
    deletedAt: null,
    ...(input.category ? { category: input.category } : {}),
    ...(input.availability ? { availability: input.availability } : {}),
    ...(input.status ? { status: input.status } : {}),
    ...(input.manufacturerId ? { manufacturerId: input.manufacturerId } : {}),
    ...(input.offer === 'ACTIVE' ? { offerActive: true } : {}),
    ...(input.offer === 'NONE' ? { offerActive: false } : {}),
    ...(input.primaryWarehouseId ? { stocks: { some: { isPrimary: true, warehouseId: input.primaryWarehouseId } } } : {}),
    ...(input.search
      ? {
          OR: [
            { name: { contains: input.search, mode: 'insensitive' } },
            { barcode: { contains: input.search, mode: 'insensitive' } },
            { activeIngredient: { contains: input.search, mode: 'insensitive' } },
            { description: { contains: input.search, mode: 'insensitive' } },
          ],
        }
      : {}),
  };
}

function uniqueTarget(error: Prisma.PrismaClientKnownRequestError): string {
  const target = error.meta?.target;
  if (Array.isArray(target)) {
    return target.join(',');
  }
  return typeof target === 'string' ? target : '';
}
