import { Prisma } from '@prisma/client';

/** Warehouses are loaded without stock rows. Product counts are queried separately. */
export const warehouseDetailsInclude = {} satisfies Prisma.WarehouseInclude;
