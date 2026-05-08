import { registerAs } from '@nestjs/config';

export default registerAs('payments', () => ({
  defaultProvider: process.env['PAYMENTS_DEFAULT_PROVIDER'] ?? 'mock',
  webhookBaseUrl:
    process.env['PAYMENTS_WEBHOOK_BASE_URL'] ?? 'http://localhost:3000/api/v1/payments/webhook',

  wave: {
    apiUrl: process.env['WAVE_API_URL'] ?? 'https://api.wave.com/v1',
    apiKey: process.env['WAVE_API_KEY'] ?? '',
    webhookSecret: process.env['WAVE_WEBHOOK_SECRET'] ?? '',
  },

  orangeMoney: {
    apiUrl:
      process.env['ORANGE_MONEY_API_URL'] ?? 'https://api.orange.com/orange-money-webpay/dev/v1',
    clientId: process.env['ORANGE_MONEY_CLIENT_ID'] ?? '',
    clientSecret: process.env['ORANGE_MONEY_CLIENT_SECRET'] ?? '',
    merchantKey: process.env['ORANGE_MONEY_MERCHANT_KEY'] ?? '',
    webhookSecret: process.env['ORANGE_MONEY_WEBHOOK_SECRET'] ?? '',
  },
}));
