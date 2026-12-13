import { Prisma } from '@prisma/client';
import { invoiceDetailsInclude } from '@/modules/invoice/types/invoice-details.include';
import { pharmacyDetailsInclude } from '@/modules/pharmacy/types/pharmacy-details.include';

/** Assignment loaded with the invoice, its order, and the pharmacy to visit. */
export const deliveryAssignmentInclude = {
  invoice: {
    include: {
      ...invoiceDetailsInclude,
      order: { include: { pharmacy: { include: pharmacyDetailsInclude } } },
    },
  },
} satisfies Prisma.DeliveryAssignmentInclude;
