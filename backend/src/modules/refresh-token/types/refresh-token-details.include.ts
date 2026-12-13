import { Prisma } from '@prisma/client';

/** Refresh tokens are loaded without their account or session relations. */
export const refreshTokenDetailsInclude = {} satisfies Prisma.RefreshTokenInclude;
