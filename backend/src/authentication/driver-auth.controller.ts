import { Body, Controller, Get, HttpCode, HttpStatus, Post, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { AuthService } from '@/authentication/auth.service';
import { RefreshTokenRequestDto } from '@/authentication/dto/request/refresh-token-request.dto';
import { SignInRequestDto } from '@/authentication/dto/request/sign-in-request.dto';
import { SignInResponseDto } from '@/authentication/dto/response/sign-in-response.dto';
import { LoggedInUser } from '@/common/decorators/requests/logged-in-user.decorator';
import { PublicRoute } from '@/common/decorators/route/public-route.decorator';
import { Roles } from '@/common/decorators/route/roles.decorator';
import { RolesGuard } from '@/common/guards/roles.guard';
import { Principal } from '@/common/auth/principal.interface';
import { JwtConfigService } from '@/config/jwt/jwt-config.service';
import { UserResponse } from '@/modules/user/dto/response/model/user.response';
import { AccountRole } from '@/modules/user/enum/account-role.enum';
import { JwtAuthGuard } from '@/modules/user/guards/jwt-auth.guard';
import { UserService } from '@/modules/user/user.service';

/**
 * Driver sign-in and the signed-in account.
 */
@ApiTags('Driver auth')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard, RolesGuard)
@Roles(AccountRole.DRIVER)
@Controller('driver/auth')
export class DriverAuthController {
  constructor(
    private readonly authService: AuthService,
    private readonly userService: UserService,
    private readonly jwtConfig: JwtConfigService,
  ) {}
  /**
   * Exchanges the driver mobile number and password for an access token and a refresh token.
   */
  @Post('sign-in')
  @PublicRoute()
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Sign in as a driver' })
  async signIn(@Body() body: SignInRequestDto): Promise<SignInResponseDto> {
    const tokens = await this.authService.signInDriver(body);
    return new SignInResponseDto(tokens.accessToken, this.jwtConfig.accessExpiresIn, tokens.refreshToken);
  }
  /**
   * Rotates a driver refresh token and returns a new access token.
   */
  @Post('refresh')
  @PublicRoute()
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Refresh a driver session' })
  async refresh(@Body() body: RefreshTokenRequestDto): Promise<SignInResponseDto> {
    const tokens = await this.authService.refreshDriver(body.refreshToken);
    return new SignInResponseDto(tokens.accessToken, this.jwtConfig.accessExpiresIn, tokens.refreshToken);
  }
  /**
   * Revokes the presented driver refresh token. The call succeeds when the token is already gone.
   */
  @Post('sign-out')
  @PublicRoute()
  @HttpCode(HttpStatus.NO_CONTENT)
  @ApiOperation({ summary: 'Sign out this driver device' })
  async signOut(@Body() body: RefreshTokenRequestDto): Promise<void> {
    await this.authService.signOutDriver(body.refreshToken);
  }
  /**
   * Returns the driver named by the access token.
   */
  @Get('me')
  @ApiOperation({ summary: 'Read the signed-in driver' })
  async getMe(@LoggedInUser() currentUser: Principal): Promise<UserResponse> {
    const user = await this.userService.getUserById(currentUser.id);
    return new UserResponse(user);
  }
}
