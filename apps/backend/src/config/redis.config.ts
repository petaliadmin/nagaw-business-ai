import { registerAs } from '@nestjs/config';

export default registerAs('redis', () => {
  const url =
    process.env['REDIS_URL'] ??
    `redis://:${encodeURIComponent(process.env['REDIS_PASSWORD'] ?? '')}@${process.env['REDIS_HOST'] ?? '127.0.0.1'}:${process.env['REDIS_PORT'] ?? '6379'}`;

  return {
    url,
    host: process.env['REDIS_HOST'] ?? '127.0.0.1',
    port: parseInt(process.env['REDIS_PORT'] ?? '6379', 10),
    username: process.env['REDIS_USERNAME'] ?? undefined,
    password: process.env['REDIS_PASSWORD'] ?? undefined,
    db: parseInt(process.env['REDIS_DB'] ?? '0', 10),
  };
});
