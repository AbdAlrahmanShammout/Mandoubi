import { Prisma } from '@prisma/client';
import { OptionalRelations } from '@/common/base/optional-relations';
import { refreshTokenDetailsInclude } from '@/modules/refresh-token/types/refresh-token-details.include';

/** Persistence payload that can construct a refresh-token entity. */
export type RefreshTokenType = OptionalRelations<Prisma.RefreshTokenGetPayload<{ include: typeof refreshTokenDetailsInclude }>>;
