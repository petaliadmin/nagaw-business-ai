import { Module } from '@nestjs/common';
import { APP_GUARD } from '@nestjs/core';
import { ConfigModule, ConfigService } from '@nestjs/config';
import { MongooseModule } from '@nestjs/mongoose';
import { ThrottlerModule, ThrottlerGuard } from '@nestjs/throttler';
import { EventEmitterModule } from '@nestjs/event-emitter';
import { CacheModule } from '@nestjs/cache-manager';
import { WinstonModule } from 'nest-winston';
import { redisStore } from 'cache-manager-ioredis-yet';
import appConfig from './config/app.config';
import mongoConfig from './config/mongo.config';
import redisConfig from './config/redis.config';
import jwtConfig from './config/jwt.config';
import openaiConfig from './config/openai.config';
import whatsappConfig from './config/whatsapp.config';
import brevoConfig from './config/brevo.config';
import paymentsConfig from './config/payments.config';
import { winstonConfig } from './config/winston.config';
import * as Modules from './modules';

@Module({
  imports: [
    ConfigModule.forRoot({
      isGlobal: true,
      load: [
        appConfig,
        mongoConfig,
        redisConfig,
        jwtConfig,
        openaiConfig,
        whatsappConfig,
        brevoConfig,
        paymentsConfig,
      ],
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
        connectionFactory: (connection: {
          on: (event: string, cb: (err: unknown) => void) => void;
        }) => {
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
      useFactory: async (config: ConfigService) => {
        const url = new URL(config.getOrThrow<string>('redis.url'));
        return {
          store: await redisStore({
            host: url.hostname,
            port: Number(url.port) || 6379,
            password: decodeURIComponent(url.password) || undefined,
          }),
          ttl: 300,
        };
      },
    }),
    ThrottlerModule.forRootAsync({
      inject: [ConfigService],
      useFactory: (config: ConfigService) => [
        {
          ttl: config.get<number>('app.throttleTtl', 60000),
          limit: config.get<number>('app.throttleLimit', 100),
        },
      ],
    }),
    EventEmitterModule.forRoot({ wildcard: true, delimiter: '.' }),
    ...Object.values(Modules),
  ],
  providers: [
    {
      provide: APP_GUARD,
      useClass: ThrottlerGuard,
    },
  ],
})
export class AppModule {}
