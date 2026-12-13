import { Prisma } from '@prisma/client';
import { invoiceDetailsInclude } from '@/modules/invoice/types/invoice-details.include';
import { pharmacyDetailsInclude } from '@/modules/pharmacy/types/pharmacy-details.include';

/** Assignment loaded with the order, its invoices, and the pharmacy to visit. */
export const deliveryAssignmentInclude = {
  order: {
    include: {
      pharmacy: { include: pharmacyDetailsInclude },
      invoices: { include: invoiceDetailsInclude, orderBy: { id: 'asc' } },
    },
  },
} satisfies Prisma.DeliveryAssignmentInclude;
