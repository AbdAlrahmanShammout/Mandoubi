import { Module } from '@nestjs/common';
import { AuthService } from '@/authentication/auth.service';
import { PharmacyModule } from '@/modules/pharmacy/pharmacy.module';
import { RefreshTokenModule } from '@/modules/refresh-token/refresh-token.module';
import { UserModule } from '@/modules/user/user.module';
import { JwtProviderModule } from '@/providers/jwt/jwt-provider.module';

/**
 * Credential checks. Audience modules register the controllers.
 */
@Module({
  imports: [JwtProviderModule, PharmacyModule, RefreshTokenModule, UserModule],
  providers: [AuthService],
  exports: [AuthService],
})
export class AuthModule {}
