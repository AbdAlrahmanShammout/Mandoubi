import { Injectable } from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { TransactionContext } from '@/common/base/transaction-context';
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
    const where = productSearchWhere(input);
    const [results, total] = await this.prisma.$transaction([
      this.prisma.product.findMany({
        where,
        include: productDetailsInclude,
        orderBy: [{ updatedAt: 'desc' }, { id: 'desc' }],
        take: input.limit,
        skip: input.offset,
      }),
      this.prisma.product.count({ where }),
    ]);
    return { items: results.map((result) => ProductMapper.toEntity(result)), total };
  }
  /** Searches name and barcode, keeps active products, and sorts by name before paging. */
  async searchCatalog(input: PharmacyCatalogSearchInput): Promise<{ readonly items: readonly ProductEntity[]; readonly total: number }> {
    const where = pharmacyCatalogWhere(input);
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

function productSearchWhere(input: ProductSearchInput): Prisma.ProductWhereInput {
  return {
    deletedAt: null,
    ...(input.category ? { category: input.category } : {}),
    ...(input.availability ? { availability: input.availability } : {}),
    ...(input.status ? { status: input.status } : {}),
    ...(input.search
      ? {
          OR: [
            { name: { contains: input.search, mode: 'insensitive' } },
            { barcode: { contains: input.search, mode: 'insensitive' } },
            { activeIngredient: { contains: input.search, mode: 'insensitive' } },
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
