import { BaseEntity } from '@/common/base/base.entity';
import { AccountRole } from '@/modules/user/enum/account-role.enum';
import { RefreshTokenZodType } from '@/modules/refresh-token/zod/refresh-token.zod';

/**
 * Stored refresh token. The raw secret never enters this object.
 */
export class RefreshTokenEntity extends BaseEntity {
  userId!: number;
  role!: AccountRole;
  sessionId!: number | null;
  tokenHash!: string;
  expiresAt!: Date;
  revokedAt!: Date | null;
  replacedById!: number | null;
  constructor(data: RefreshTokenZodType) {
    super();
    Object.assign(this, data);
  }
}
