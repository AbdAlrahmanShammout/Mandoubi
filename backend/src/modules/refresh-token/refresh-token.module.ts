import { Module } from '@nestjs/common';
import { PharmacyModule } from '@/modules/pharmacy/pharmacy.module';
import { RefreshTokenPrismaRepository } from '@/modules/refresh-token/repository/refresh-token-prisma.repository';
import { RefreshTokenRepository } from '@/modules/refresh-token/repository/refresh-token.repository';
import { RefreshTokenService } from '@/modules/refresh-token/refresh-token.service';
import { UserModule } from '@/modules/user/user.module';
import { DatabaseProviderModule } from '@/providers/database/database-provider.module';

/**
 * Opaque refresh tokens for the admin dashboard and the mobile apps.
 */
@Module({
  imports: [DatabaseProviderModule, PharmacyModule, UserModule],
  providers: [RefreshTokenService, { provide: RefreshTokenRepository, useClass: RefreshTokenPrismaRepository }],
  exports: [RefreshTokenService],
})
export class RefreshTokenModule {}
