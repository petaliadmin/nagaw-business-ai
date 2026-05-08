import { Injectable, UnauthorizedException, Logger } from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import { ConfigService } from '@nestjs/config';
import { InjectModel } from '@nestjs/mongoose';
import { Model } from 'mongoose';
import { CACHE_MANAGER } from '@nestjs/cache-manager';
import { Inject } from '@nestjs/common';
import { Cache } from 'cache-manager';
import { UsersService } from '../users/users.service';
import { WhatsAppService } from '../whatsapp/whatsapp.service';
import { JwtPayload } from './interfaces/jwt-payload.interface';
import { UserDocument, UserRole } from '../users/schemas/user.schema';
import { OtpSession } from './schemas/otp-session.schema';
import { OtpSessionDocument } from './schemas/otp-session.schema';

@Injectable()
export class AuthService {
  private readonly logger = new Logger(AuthService.name);

  constructor(
    private readonly usersService: UsersService,
    private readonly jwtService: JwtService,
    private readonly config: ConfigService,
    private readonly whatsapp: WhatsAppService,
    @Inject(CACHE_MANAGER) private readonly cache: Cache,
    @InjectModel(OtpSession.name) private readonly otpModel: Model<OtpSessionDocument>,
  ) {}

  async requestOtp(phone: string): Promise<{ message: string }> {
    const otp = this.generateOtp();
    const ttlSeconds = 300;

    await this.cache.set(`otp:${phone}`, otp, ttlSeconds * 1000);

    try {
      await this.whatsapp.sendOtp(this.normalizePhone(phone), otp);
    } catch (err) {
      this.logger.error(`Failed to send OTP via WhatsApp to ${phone}: ${(err as Error).message}`);
    }

    this.logger.log(`OTP for ${phone}: ${otp}`);

    return { message: 'OTP sent' };
  }

  private normalizePhone(phone: string): string {
    return phone.replace(/^\+/, '').replace(/\s+/g, '');
  }

  async verifyOtp(
    phone: string,
    otp: string,
  ): Promise<{
    accessToken: string;
    refreshToken: string;
    user: ReturnType<typeof AuthService.toUserPayload>;
  }> {
    const storedOtp = await this.cache.get<string>(`otp:${phone}`);

    if (!storedOtp || storedOtp !== otp) {
      throw new UnauthorizedException('Invalid or expired OTP');
    }

    await this.cache.del(`otp:${phone}`);

    let user = await this.usersService.findByPhone(phone);
    if (!user) {
      user = await this.usersService.createFromPhone(phone);
    }

    const tokens = await this.generateTokens(user);
    return { ...tokens, user: AuthService.toUserPayload(user) };
  }

  static toUserPayload(user: UserDocument): {
    id: string;
    phone: string;
    email?: string;
    name?: string;
    businessName?: string;
    role: UserRole;
  } {
    return {
      id: (user._id as { toString(): string }).toString(),
      phone: user.phone,
      email: user.email,
      name: user.name,
      businessName: user.businessName,
      role: user.role ?? UserRole.OWNER,
    };
  }

  async refreshTokens(
    refreshToken: string,
  ): Promise<{ accessToken: string; refreshToken: string }> {
    try {
      const payload = this.jwtService.verify<JwtPayload>(refreshToken, {
        secret: this.config.getOrThrow<string>('jwt.refreshSecret'),
      });

      const isRevoked = await this.cache.get<boolean>(`revoked:${refreshToken}`);
      if (isRevoked) {
        throw new UnauthorizedException('Token revoked');
      }

      const user = await this.usersService.findById(payload.sub);
      if (!user) {
        throw new UnauthorizedException('User not found');
      }

      await this.revokeToken(refreshToken);
      return this.generateTokens(user);
    } catch {
      throw new UnauthorizedException('Invalid refresh token');
    }
  }

  async logout(refreshToken: string): Promise<void> {
    await this.revokeToken(refreshToken);
  }

  private async generateTokens(
    user: UserDocument,
  ): Promise<{ accessToken: string; refreshToken: string }> {
    const payload: JwtPayload = {
      sub: (user._id as { toString(): string }).toString(),
      merchantId: (user._id as { toString(): string }).toString(),
      phone: user.phone,
      email: user.email,
      role: user.role ?? UserRole.OWNER,
    };

    const [accessToken, refreshToken] = await Promise.all([
      this.jwtService.signAsync(payload, {
        secret: this.config.getOrThrow<string>('jwt.accessSecret'),
        expiresIn: this.config.get<string>('jwt.accessExpiresIn', '15m'),
      }),
      this.jwtService.signAsync(payload, {
        secret: this.config.getOrThrow<string>('jwt.refreshSecret'),
        expiresIn: this.config.get<string>('jwt.refreshExpiresIn', '7d'),
      }),
    ]);

    return { accessToken, refreshToken };
  }

  private async revokeToken(token: string): Promise<void> {
    const sevenDays = 7 * 24 * 60 * 60 * 1000;
    await this.cache.set(`revoked:${token}`, true, sevenDays);
  }

  private generateOtp(): string {
    return String(Math.floor(100000 + Math.random() * 900000));
  }
}
