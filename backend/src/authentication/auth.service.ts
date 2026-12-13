import { Injectable } from '@nestjs/common';
import { comparePassword, hashPassword } from '@/common/helpers/password.helper';
import { UnauthenticatedException } from '@/common/exceptions/unauthenticated.exception';
import { IssuedTokens } from '@/authentication/types/issued-tokens';
import { SignInInput } from '@/authentication/types/sign-in.input';
import { SignOutPharmacyInput } from '@/authentication/types/sign-out-pharmacy.input';
import { PharmacyService } from '@/modules/pharmacy/pharmacy.service';
import { PharmacySessionService } from '@/modules/pharmacy/pharmacy-session.service';
import { RotateRefreshTokenInput } from '@/modules/refresh-token/defs/refresh-token.defs';
import { RefreshTokenService } from '@/modules/refresh-token/refresh-token.service';
import { AccountRole } from '@/modules/user/enum/account-role.enum';
import { AccountStatus } from '@/modules/user/enum/account-status.enum';
import { UserEntity } from '@/modules/user/entity/user.entity';
import { UserService } from '@/modules/user/user.service';
import { JwtTokenService } from '@/providers/jwt/jwt-token.service';

const INVALID_CREDENTIALS_MESSAGE = 'The mobile number or password is incorrect';

/**
 * Checks a mobile number and password, then issues tokens for that account.
 */
@Injectable()
export class AuthService {
  constructor(
    private readonly userService: UserService,
    private readonly pharmacySessionService: PharmacySessionService,
    private readonly pharmacyService: PharmacyService,
    private readonly jwtTokenService: JwtTokenService,
    private readonly refreshTokenService: RefreshTokenService,
  ) {}
  /**
   * Signs in an administrator and issues a refresh token for this browser.
   * Creates the bootstrap account on first use.
   */
  async signInAdmin(input: SignInInput): Promise<IssuedTokens> {
    await this.userService.ensureBootstrapAdmin();
    const user = await this.authenticateActive(input, AccountRole.ADMIN);
    const refreshToken = await this.refreshTokenService.issue({ userId: user.id, role: user.role });
    return this.pair(user.id, user.role, refreshToken);
  }
  /**
   * Signs in a driver and issues a refresh token for this device.
   */
  async signInDriver(input: SignInInput): Promise<IssuedTokens> {
    const user = await this.authenticateActive(input, AccountRole.DRIVER);
    const refreshToken = await this.refreshTokenService.issue({ userId: user.id, role: user.role });
    return this.pair(user.id, user.role, refreshToken);
  }
  /**
   * Signs in a pharmacy, replaces its server session, and issues a refresh token.
   */
  async signInPharmacy(input: SignInInput): Promise<IssuedTokens> {
    const user = await this.userService.findUserByMobileNumber(input.mobileNumber);
    const passwordMatches = user ? await comparePassword(input.password, user.passwordHash) : await this.burnPasswordWork(input.password);
    if (!user || !passwordMatches || user.role !== AccountRole.PHARMACY || user.pharmacyId === null) {
      throw new UnauthenticatedException(INVALID_CREDENTIALS_MESSAGE);
    }
    await this.assertPharmacyCanSignIn(user.status, user.pharmacyId);
    if (user.status !== AccountStatus.ACTIVE) {
      throw new UnauthenticatedException(INVALID_CREDENTIALS_MESSAGE);
    }
    const session = await this.pharmacySessionService.openSession(user.pharmacyId);
    const refreshToken = await this.refreshTokenService.replaceForUser({ userId: user.id, role: user.role, sessionId: session.id });
    return this.pair(user.id, user.role, refreshToken, session.id);
  }
  /**
   * Exchanges a pharmacy refresh token for a new access token and refresh token.
   */
  async refreshPharmacy(refreshToken: string): Promise<IssuedTokens> {
    return this.refreshForRole({ refreshToken, role: AccountRole.PHARMACY });
  }
  /**
   * Exchanges a driver refresh token for a new access token and refresh token.
   */
  async refreshDriver(refreshToken: string): Promise<IssuedTokens> {
    return this.refreshForRole({ refreshToken, role: AccountRole.DRIVER });
  }
  /**
   * Exchanges an administrator refresh token for a new access token and refresh token.
   */
  async refreshAdmin(refreshToken: string): Promise<IssuedTokens> {
    return this.refreshForRole({ refreshToken, role: AccountRole.ADMIN });
  }
  /**
   * Revokes the pharmacy session and every refresh token for that account.
   */
  async signOutPharmacy(input: SignOutPharmacyInput): Promise<void> {
    await this.refreshTokenService.revokeActiveByUserId(input.userId);
    await this.pharmacySessionService.closeSession(input.pharmacyId);
  }
  /**
   * Revokes the presented driver refresh token. Other devices stay signed in.
   */
  async signOutDriver(refreshToken: string): Promise<void> {
    await this.refreshTokenService.revokePresented({ refreshToken, role: AccountRole.DRIVER });
  }
  /**
   * Revokes the presented administrator refresh token. Other browsers stay signed in.
   */
  async signOutAdmin(refreshToken: string): Promise<void> {
    await this.refreshTokenService.revokePresented({ refreshToken, role: AccountRole.ADMIN });
  }
  private async authenticateActive(input: SignInInput, role: AccountRole): Promise<UserEntity> {
    const user = await this.userService.findUserByMobileNumber(input.mobileNumber);
    const passwordMatches = user ? await comparePassword(input.password, user.passwordHash) : await this.burnPasswordWork(input.password);
    if (!user || !passwordMatches || user.status !== AccountStatus.ACTIVE || user.role !== role) {
      throw new UnauthenticatedException(INVALID_CREDENTIALS_MESSAGE);
    }
    return user;
  }
  private async refreshForRole(input: RotateRefreshTokenInput): Promise<IssuedTokens> {
    const rotated = await this.refreshTokenService.rotate(input);
    return this.pair(rotated.userId, rotated.role, rotated.refreshToken, rotated.sessionId ?? undefined);
  }
  private pair(userId: number, role: string, refreshToken: string, sessionId?: number): IssuedTokens {
    return {
      accessToken: this.jwtTokenService.signAccessToken({ userId, role, sessionId }),
      refreshToken,
    };
  }
  private async assertPharmacyCanSignIn(status: AccountStatus, pharmacyId: number): Promise<void> {
    if (status === AccountStatus.PENDING) {
      throw new UnauthenticatedException('الحساب بانتظار موافقة الإدارة', 'ACCOUNT_PENDING');
    }
    if (status === AccountStatus.REJECTED) {
      const pharmacy = await this.pharmacyService.getPharmacyById(pharmacyId);
      const reason = pharmacy.rejectionReason;
      const message = reason ? `تم رفض الحساب. السبب: ${reason}` : 'تم رفض الحساب';
      throw new UnauthenticatedException(message, 'ACCOUNT_REJECTED');
    }
  }
  private async burnPasswordWork(password: string): Promise<false> {
    await hashPassword(password);
    return false;
  }
}
