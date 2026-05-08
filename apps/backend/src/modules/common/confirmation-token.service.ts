import { Inject, Injectable, ForbiddenException, Logger } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { CACHE_MANAGER } from '@nestjs/cache-manager';
import type { Cache } from 'cache-manager';
import { createHmac, randomBytes, timingSafeEqual } from 'crypto';

export interface ConfirmationTokenPayload {
  merchantId: string;
  sessionId: string;
  action: string;
  targetId?: string;
  exp: number;
}

const TTL_SECONDS = 5 * 60;

const base64url = (buf: Buffer): string =>
  buf.toString('base64').replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');

const fromBase64url = (s: string): Buffer =>
  Buffer.from(s.replace(/-/g, '+').replace(/_/g, '/'), 'base64');

@Injectable()
export class ConfirmationTokenService {
  private readonly logger = new Logger(ConfirmationTokenService.name);
  private readonly secret: string;

  constructor(
    private readonly config: ConfigService,
    @Inject(CACHE_MANAGER) private readonly cache: Cache,
  ) {
    this.secret =
      this.config.get<string>('CONFIRMATION_TOKEN_SECRET') ??
      this.config.get<string>('JWT_SECRET') ??
      'dev-confirmation-secret-change-me';
  }

  async issue(payload: Omit<ConfirmationTokenPayload, 'exp'>): Promise<string> {
    const exp = Math.floor(Date.now() / 1000) + TTL_SECONDS;
    const nonce = base64url(randomBytes(8));
    const fullPayload: ConfirmationTokenPayload & { nonce: string } = {
      ...payload,
      exp,
      nonce,
    };
    const body = base64url(Buffer.from(JSON.stringify(fullPayload)));
    const sig = base64url(createHmac('sha256', this.secret).update(body).digest());
    const token = `${body}.${sig}`;

    await this.cache.set(this.cacheKey(token), '1', TTL_SECONDS * 1000);
    return token;
  }

  async verifyAndConsume(
    token: string | undefined,
    expected: { merchantId: string; action: string; targetId?: string },
  ): Promise<ConfirmationTokenPayload> {
    if (!token) {
      throw new ForbiddenException('Confirmation token required');
    }

    const [body, sig] = token.split('.');
    if (!body || !sig) throw new ForbiddenException('Malformed confirmation token');

    const expected_sig = createHmac('sha256', this.secret).update(body).digest();
    const provided_sig = fromBase64url(sig);
    if (
      provided_sig.length !== expected_sig.length ||
      !timingSafeEqual(provided_sig, expected_sig)
    ) {
      throw new ForbiddenException('Invalid confirmation token signature');
    }

    let payload: ConfirmationTokenPayload;
    try {
      payload = JSON.parse(fromBase64url(body).toString('utf8')) as ConfirmationTokenPayload;
    } catch {
      throw new ForbiddenException('Invalid confirmation token payload');
    }

    if (payload.exp * 1000 < Date.now()) {
      throw new ForbiddenException('Confirmation token expired');
    }
    if (payload.merchantId !== expected.merchantId) {
      throw new ForbiddenException('Confirmation token merchant mismatch');
    }
    if (payload.action !== expected.action) {
      throw new ForbiddenException(
        `Confirmation token action mismatch (got ${payload.action}, expected ${expected.action})`,
      );
    }
    if (expected.targetId && payload.targetId && payload.targetId !== expected.targetId) {
      throw new ForbiddenException('Confirmation token target mismatch');
    }

    const key = this.cacheKey(token);
    const present = await this.cache.get<string>(key);
    if (!present) {
      throw new ForbiddenException('Confirmation token already consumed or unknown');
    }
    await this.cache.del(key);

    return payload;
  }

  private cacheKey(token: string): string {
    return `confirm:${token}`;
  }
}
