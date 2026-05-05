import { registerAs } from '@nestjs/config';

export default registerAs('app', () => ({
  port: parseInt(process.env['PORT'] ?? '3000', 10),
  nodeEnv: process.env['NODE_ENV'] ?? 'development',
  corsOrigins: (process.env['CORS_ORIGINS'] ?? '').split(',').filter(Boolean),
  throttleTtl: parseInt(process.env['THROTTLE_TTL'] ?? '60000', 10),
  throttleLimit: parseInt(process.env['THROTTLE_LIMIT'] ?? '100', 10),
}));
