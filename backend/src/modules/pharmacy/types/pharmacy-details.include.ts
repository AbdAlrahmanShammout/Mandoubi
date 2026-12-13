import { Prisma } from '@prisma/client';

/** Pharmacy rows include the governorate and area used to compose the address. */
export const pharmacyDetailsInclude = {
  governorate: true,
  area: true,
} satisfies Prisma.PharmacyInclude;
