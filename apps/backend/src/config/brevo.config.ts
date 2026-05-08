import { registerAs } from '@nestjs/config';

export default registerAs('brevo', () => ({
  apiKey: process.env['BREVO_API_KEY'] ?? '',
  senderEmail: process.env['BREVO_SENDER_EMAIL'] ?? 'noreply@nagaw.sn',
  senderName: process.env['BREVO_SENDER_NAME'] ?? 'NAGAW Business AI',
}));
