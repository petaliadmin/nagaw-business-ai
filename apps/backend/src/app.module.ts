import { Module } from '@nestjs/common';
import { ConfigModule, ConfigService } from '@nestjs/config';
import { MongooseModule } from '@nestjs/mongoose';
import { ThrottlerModule } from '@nestjs/throttler';
import { EventEmitterModule } from '@nestjs/event-emitter';
import { CacheModule } from '@nestjs/cache-manager';
import { WinstonModule } from 'nest-winston';
import { createClient } from 'ioredis';
import { redisStore } from 'cache-manager-ioredis-yet';
import appConfig from './config/app.config';
import mongoConfig from './config/mongo.config';
import redisConfig from './config/redis.config';
import jwtConfig from './config/jwt.config';
import openaiConfig from './config/openai.config';
import whatsappConfig from './config/whatsapp.config';
import smtpConfig from './config/smtp.config';
import { winstonConfig } from './config/winston.config';
import { AuthModule } from './modules/auth/auth.module';
import { UsersModule } from './modules/users/users.module';
import { CustomersModule } from './modules/customers/customers.module';
import { ProductsModule } from './modules/products/products.module';
import { InvoicesModule } from './modules/invoices/invoices.module';
import { QuotesModule } from './modules/quotes/quotes.module';
import { ConversationsModule } from './modules/conversations/conversations.module';
import { PaymentsModule } from './modules/payments/payments.module';
import { NotificationsModule } from './modules/notifications/notifications.module';
import { WhatsAppModule } from './modules/whatsapp/whatsapp.module';
import { EmailModule } from './modules/email/email.module';
import { AiModule } from './modules/ai/ai.module';
import { PdfModule } from './modules/pdf/pdf.module';
import { RemindersModule } from './modules/reminders/reminders.module';
import { AuditModule } from './modules/audit/audit.module';
import { HealthModule } from './modules/health/health.module';
import { MetricsModule } from './modules/metrics/metrics.module';

@Module({
  imports: [
    ConfigModule.forRoot({
      isGlobal: true,
      load: [appConfig, mongoConfig, redisConfig, jwtConfig, openaiConfig, whatsappConfig, smtpConfig],
      envFilePath: ['.env.local', '.env'],
    }),
    WinstonModule.forRootAsync({
      useFactory: () => winstonConfig,
    }),
    MongooseModule.forRootAsync({
      inject: [ConfigService],
      useFactory: (config: ConfigService) => ({
        uri: config.getOrThrow<string>('mongo.uri'),
        retryWrites: true,
        retryAttempts: 5,
        retryDelay: 1000,
        connectionFactory: (connection: { on: (event: string, cb: (err: unknown) => void) => void }) => {
          connection.on('error', (err: unknown) => {
            console.error('MongoDB connection error:', err);
          });
          return connection;
        },
      }),
    }),
    CacheModule.registerAsync({
      isGlobal: true,
      inject: [ConfigService],
      useFactory: async (config: ConfigService) => ({
        store: await redisStore({
          client: createClient({ url: config.getOrThrow<string>('redis.url') }),
        }),
        ttl: 300,
      }),
    }),
    ThrottlerModule.forRootAsync({
      inject: [ConfigService],
      useFactory: (config: ConfigService) => ([{
        ttl: config.get<number>('app.throttleTtl', 60000),
        limit: config.get<number>('app.throttleLimit', 100),
      }]),
    }),
    EventEmitterModule.forRoot({ wildcard: true, delimiter: '.' }),
    AuthModule,
    UsersModule,
    CustomersModule,
    ProductsModule,
    InvoicesModule,
    QuotesModule,
    ConversationsModule,
    PaymentsModule,
    NotificationsModule,
    WhatsAppModule,
    EmailModule,
    AiModule,
    PdfModule,
    RemindersModule,
    AuditModule,
    HealthModule,
    MetricsModule,
  ],
})
export class AppModule {}
