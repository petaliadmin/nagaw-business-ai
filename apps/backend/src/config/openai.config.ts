import { registerAs } from '@nestjs/config';

export default registerAs('openai', () => ({
  apiKey: process.env['OPENAI_API_KEY'] ?? '',
  model: process.env['OPENAI_MODEL'] ?? 'gpt-4o',
  maxTokens: parseInt(process.env['OPENAI_MAX_TOKENS'] ?? '1024', 10),
  confidenceThreshold: parseFloat(process.env['AI_CONFIDENCE_THRESHOLD'] ?? '0.9'),
}));
