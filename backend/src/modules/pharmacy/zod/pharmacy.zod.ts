import { z } from 'zod';
import { BaseZodSchema } from '@/common/base/base.zod';
import { AccountStatus } from '@/modules/user/enum/account-status.enum';

/**
 * Construction shape of a pharmacy profile.
 */
export const PharmacyZodSchema = BaseZodSchema.extend({
  name: z.string(),
  licenseHolderName: z.string(),
  mobileNumber: z.string(),
  governorateId: z.number(),
  governorateName: z.string(),
  areaId: z.number(),
  areaName: z.string(),
  addressDetail: z.string(),
  address: z.string(),
  rejectionReason: z.string().nullable(),
  status: z.nativeEnum(AccountStatus),
});

export type PharmacyZodType = z.infer<typeof PharmacyZodSchema>;
