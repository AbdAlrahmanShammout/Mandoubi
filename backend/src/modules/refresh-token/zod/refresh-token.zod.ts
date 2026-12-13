import { z } from 'zod';
import { BaseZodSchema } from '@/common/base/base.zod';
import { AccountRole } from '@/modules/user/enum/account-role.enum';

/**
 * Construction shape of one stored refresh token.
 */
export const RefreshTokenZodSchema = BaseZodSchema.extend({
  userId: z.number(),
  role: z.nativeEnum(AccountRole),
  sessionId: z.number().nullable(),
  tokenHash: z.string(),
  expiresAt: z.date(),
  revokedAt: z.date().nullable(),
  replacedById: z.number().nullable(),
});

export type RefreshTokenZodType = z.infer<typeof RefreshTokenZodSchema>;
