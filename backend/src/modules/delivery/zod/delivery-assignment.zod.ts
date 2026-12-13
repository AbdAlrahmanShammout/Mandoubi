import { z } from 'zod';
import { BaseZodSchema } from '@/common/base/base.zod';

/**
 * Construction shape of one order assignment.
 */
export const DeliveryAssignmentZodSchema = BaseZodSchema.omit({ deletedAt: true }).extend({
  orderId: z.number(),
  driverId: z.number(),
  assignedByUserId: z.number(),
});

export type DeliveryAssignmentZodType = z.infer<typeof DeliveryAssignmentZodSchema>;
