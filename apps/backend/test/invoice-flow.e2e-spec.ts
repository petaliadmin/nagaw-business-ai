/**
 * End-to-end test for the invoice flow:
 *   POST /auth/otp/request → POST /auth/otp/verify
 *   → POST /customers (create)
 *   → POST /invoices (create)
 *   → POST /invoices/:id/send WITHOUT token  (must 403)
 *   → POST /invoices/:id/prepare-send         (issues confirmation token)
 *   → POST /invoices/:id/send with token      (200, status=sent, invoice.sent event)
 *
 * The test boots a minimal NestJS app wired to mongodb-memory-server and an
 * in-process cache. WhatsApp / email side-effects are stubbed so we can assert
 * outbound dispatch without hitting Meta's API.
 */
import 'reflect-metadata';
import { INestApplication, ValidationPipe, VersioningType } from '@nestjs/common';
import { Test, TestingModule } from '@nestjs/testing';
import { ConfigModule, ConfigService } from '@nestjs/config';
import { MongooseModule } from '@nestjs/mongoose';
import { JwtModule } from '@nestjs/jwt';
import { PassportModule } from '@nestjs/passport';
import { CacheModule, CACHE_MANAGER } from '@nestjs/cache-manager';
import { EventEmitterModule, EventEmitter2 } from '@nestjs/event-emitter';
import { MongoMemoryServer } from 'mongodb-memory-server';
import mongoose from 'mongoose';
import type { Cache } from 'cache-manager';
import request from 'supertest';

import jwtConfig from '../src/config/jwt.config';
import appConfig from '../src/config/app.config';

import { CommonModule } from '../src/modules/common/common.module';
import { UsersModule } from '../src/modules/users/users.module';
import { CustomersModule } from '../src/modules/customers/customers.module';
import { ProductsModule } from '../src/modules/products/products.module';
import { InvoicesModule } from '../src/modules/invoices/invoices.module';

import { AuthService } from '../src/modules/auth/auth.service';
import { AuthController } from '../src/modules/auth/auth.controller';
import { JwtStrategy } from '../src/modules/auth/strategies/jwt.strategy';
import { OtpSession, OtpSessionSchema } from '../src/modules/auth/schemas/otp-session.schema';
import { WhatsAppService } from '../src/modules/whatsapp/whatsapp.service';

jest.setTimeout(180_000);

// Windows mongod startup is slow.
process.env.MONGOMS_INSTANCE_START_TIMEOUT = process.env.MONGOMS_INSTANCE_START_TIMEOUT ?? '60000';
process.env.MONGOMS_INSTANCE_KILL_TIMEOUT = process.env.MONGOMS_INSTANCE_KILL_TIMEOUT ?? '30000';
process.env.NODE_ENV = 'test';
process.env.JWT_ACCESS_SECRET = 'e2e-access-secret';
process.env.JWT_REFRESH_SECRET = 'e2e-refresh-secret';

class WhatsAppStub {
  public sentOtps: Array<{ to: string; code: string }> = [];
  public sentMessages: Array<{ to: string; message: string }> = [];

  async sendOtp(to: string, code: string): Promise<void> {
    this.sentOtps.push({ to, code });
  }

  async sendMessage(to: string, message: string): Promise<void> {
    this.sentMessages.push({ to, message });
  }

  async sendDocument(): Promise<void> {
    /* noop */
  }

  async sendTemplate(): Promise<void> {
    /* noop */
  }

  verifyWebhook(): string {
    return 'ok';
  }
}

describe('Invoice flow (e2e)', () => {
  let mongod: MongoMemoryServer;
  let app: INestApplication;
  let moduleRef: TestingModule;
  let whatsappStub: WhatsAppStub;
  let cache: Cache;
  let emitter: EventEmitter2;

  beforeAll(async () => {
    mongod = await MongoMemoryServer.create({ instance: { storageEngine: 'wiredTiger' } });
    const uri = mongod.getUri();

    whatsappStub = new WhatsAppStub();

    moduleRef = await Test.createTestingModule({
      imports: [
        ConfigModule.forRoot({ isGlobal: true, load: [jwtConfig, appConfig] }),
        MongooseModule.forRoot(uri),
        CacheModule.register({ isGlobal: true, ttl: 60_000 }),
        EventEmitterModule.forRoot({ wildcard: true, delimiter: '.' }),
        PassportModule.register({ defaultStrategy: 'jwt' }),
        JwtModule.register({}),
        MongooseModule.forFeature([{ name: OtpSession.name, schema: OtpSessionSchema }]),
        CommonModule,
        UsersModule,
        CustomersModule,
        ProductsModule,
        InvoicesModule,
      ],
      controllers: [AuthController],
      providers: [AuthService, JwtStrategy, { provide: WhatsAppService, useValue: whatsappStub }],
    }).compile();

    app = moduleRef.createNestApplication();
    app.setGlobalPrefix('api');
    app.enableVersioning({ type: VersioningType.URI, defaultVersion: '1' });
    app.useGlobalPipes(
      new ValidationPipe({
        whitelist: true,
        forbidNonWhitelisted: true,
        transform: true,
        transformOptions: { enableImplicitConversion: true },
      }),
    );

    await app.init();

    cache = moduleRef.get<Cache>(CACHE_MANAGER);
    emitter = moduleRef.get(EventEmitter2);
  });

  afterAll(async () => {
    await app?.close();
    await mongoose.disconnect();
    await mongod?.stop();
  });

  it('runs OTP → create customer → create invoice → prepare-send → send with confirmation', async () => {
    const phone = '+221770000010';

    // 1. Request OTP
    const otpReq = await request(app.getHttpServer())
      .post('/api/v1/auth/otp/request')
      .send({ phone })
      .expect(200);
    expect(otpReq.body.data?.message ?? otpReq.body.message).toBe('OTP sent');

    // OTP is stored in cache under `otp:<phone>` (see AuthService).
    const otp = await cache.get<string>(`otp:${phone}`);
    expect(otp).toMatch(/^\d{6}$/);

    // 2. Verify OTP → tokens
    const verify = await request(app.getHttpServer())
      .post('/api/v1/auth/otp/verify')
      .send({ phone, otp })
      .expect(200);

    const verifyData = (verify.body.data ?? verify.body) as {
      accessToken: string;
      refreshToken: string;
    };
    expect(verifyData.accessToken).toBeTruthy();
    const auth = `Bearer ${verifyData.accessToken}`;

    // 3. Create customer
    const customerRes = await request(app.getHttpServer())
      .post('/api/v1/customers')
      .set('Authorization', auth)
      .send({ name: 'Awa Diop', phone: '+221770000099' })
      .expect(201);
    const customer = (customerRes.body.data ?? customerRes.body) as { _id: string };
    expect(customer._id).toBeTruthy();

    // 4. Create invoice (with idempotency key)
    const idemKey = 'a3bb189e-8bf9-4fc6-9fd0-c2bfa3b35cf1';
    const invoiceRes = await request(app.getHttpServer())
      .post('/api/v1/invoices')
      .set('Authorization', auth)
      .set('Idempotency-Key', idemKey)
      .send({
        customerId: customer._id,
        lineItems: [{ name: 'Riz parfumé 25kg', quantity: 2, unitPrice: 12500 }],
        currency: 'XOF',
        language: 'fr',
      })
      .expect(201);
    const invoice = (invoiceRes.body.data ?? invoiceRes.body) as {
      _id: string;
      total: number;
      number: string;
      status: string;
    };
    expect(invoice._id).toBeTruthy();
    expect(invoice.total).toBe(25000);
    expect(invoice.number).toMatch(/^FAC-/);
    expect(invoice.status).toBe('draft');

    // 4b. Repeating the same idempotency key returns the same invoice.
    const dup = await request(app.getHttpServer())
      .post('/api/v1/invoices')
      .set('Authorization', auth)
      .set('Idempotency-Key', idemKey)
      .send({
        customerId: customer._id,
        lineItems: [{ name: 'Riz parfumé 25kg', quantity: 2, unitPrice: 12500 }],
        currency: 'XOF',
        language: 'fr',
      })
      .expect(201);
    const dupBody = (dup.body.data ?? dup.body) as { _id: string };
    expect(dupBody._id).toBe(invoice._id);

    // 5. Sending with a forged/invalid confirmation token must be refused.
    await request(app.getHttpServer())
      .post(`/api/v1/invoices/${invoice._id}/send`)
      .set('Authorization', auth)
      .send({ confirmationToken: 'not-a-real-token.signature', channel: 'whatsapp' })
      .expect(403);

    // 6. Prepare-send issues a token.
    const prepRes = await request(app.getHttpServer())
      .post(`/api/v1/invoices/${invoice._id}/prepare-send`)
      .set('Authorization', auth)
      .expect(200);
    const prepData = (prepRes.body.data ?? prepRes.body) as {
      confirmationToken: string;
      expiresInSeconds: number;
    };
    expect(prepData.confirmationToken).toMatch(/\./);
    expect(prepData.expiresInSeconds).toBe(300);

    // Capture invoice.sent events.
    const sentEvents: unknown[] = [];
    emitter.on('invoice.sent', (e) => sentEvents.push(e));

    // 7. Send WITH token → 200, status=sent.
    const sendRes = await request(app.getHttpServer())
      .post(`/api/v1/invoices/${invoice._id}/send`)
      .set('Authorization', auth)
      .send({ confirmationToken: prepData.confirmationToken, channel: 'whatsapp' })
      .expect(200);
    const sent = (sendRes.body.data ?? sendRes.body) as { status: string };
    expect(sent.status).toBe('sent');
    expect(sentEvents.length).toBe(1);

    // 8. Replaying the same token must fail (single-use).
    await request(app.getHttpServer())
      .post(`/api/v1/invoices/${invoice._id}/send`)
      .set('Authorization', auth)
      .send({ confirmationToken: prepData.confirmationToken, channel: 'whatsapp' })
      .expect(403);
  });

  it('rejects unauthenticated invoice creation', async () => {
    await request(app.getHttpServer())
      .post('/api/v1/invoices')
      .send({ customerId: 'x', lineItems: [] })
      .expect(401);
  });

  it('rejects malformed OTP verify payload (validation pipe)', async () => {
    await request(app.getHttpServer())
      .post('/api/v1/auth/otp/verify')
      .send({ phone: '+221770000010', otp: 'not-a-code', extra: 'field' })
      .expect(400);
  });
});
