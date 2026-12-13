import { Prisma } from '@prisma/client';
import { invoiceDetailsInclude } from '@/modules/invoice/types/invoice-details.include';
import { pharmacyDetailsInclude } from '@/modules/pharmacy/types/pharmacy-details.include';

/** Order loaded with the pharmacy and each invoice's snapshotted lines. */
export const orderDetailsInclude = {
  pharmacy: { include: pharmacyDetailsInclude },
  invoices: { include: invoiceDetailsInclude, orderBy: { id: 'asc' } },
  assignment: true,
} satisfies Prisma.OrderInclude;
