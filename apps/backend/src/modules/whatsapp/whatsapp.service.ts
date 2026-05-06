import { Injectable, Logger, UnauthorizedException } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import axios, { AxiosInstance } from 'axios';

interface WhatsAppTextMessage {
  messaging_product: 'whatsapp';
  to: string;
  type: 'text';
  text: { body: string };
}

interface WhatsAppDocumentMessage {
  messaging_product: 'whatsapp';
  to: string;
  type: 'document';
  document: { id: string; filename: string };
}

@Injectable()
export class WhatsAppService {
  private readonly logger = new Logger(WhatsAppService.name);
  private readonly client: AxiosInstance;
  private readonly apiUrl: string;
  private readonly phoneNumberId: string;
  private readonly webhookVerifyToken: string;

  constructor(private readonly configService: ConfigService) {
    this.apiUrl = this.configService.get<string>('WHATSAPP_API_URL', 'https://graph.facebook.com/v18.0');
    this.phoneNumberId = this.configService.get<string>('WHATSAPP_PHONE_NUMBER_ID', '');
    this.webhookVerifyToken = this.configService.get<string>('WHATSAPP_WEBHOOK_VERIFY_TOKEN', '');

    const accessToken = this.configService.get<string>('WHATSAPP_ACCESS_TOKEN', '');

    this.client = axios.create({
      baseURL: this.apiUrl,
      headers: {
        Authorization: `Bearer ${accessToken}`,
        'Content-Type': 'application/json',
      },
      timeout: 15000,
    });
  }

  async sendMessage(to: string, message: string): Promise<void> {
    const payload: WhatsAppTextMessage = {
      messaging_product: 'whatsapp',
      to,
      type: 'text',
      text: { body: message },
    };

    await this.withRetry(() =>
      this.client.post(`/${this.phoneNumberId}/messages`, payload),
    );
  }

  async sendDocument(to: string, pdfBuffer: Buffer, filename: string): Promise<void> {
    const mediaId = await this.uploadMedia(pdfBuffer, filename);

    const payload: WhatsAppDocumentMessage = {
      messaging_product: 'whatsapp',
      to,
      type: 'document',
      document: { id: mediaId, filename },
    };

    await this.withRetry(() =>
      this.client.post(`/${this.phoneNumberId}/messages`, payload),
    );
  }

  verifyWebhook(mode: string, token: string, challenge: string): string {
    if (mode === 'subscribe' && token === this.webhookVerifyToken) {
      return challenge;
    }
    throw new UnauthorizedException('Webhook verification failed');
  }

  private async uploadMedia(pdfBuffer: Buffer, filename: string): Promise<string> {
    const FormData = (await import('form-data')).default;
    const form = new FormData();
    form.append('file', pdfBuffer, { filename, contentType: 'application/pdf' });
    form.append('messaging_product', 'whatsapp');
    form.append('type', 'application/pdf');

    const response = await this.withRetry(() =>
      this.client.post(`/${this.phoneNumberId}/media`, form, {
        headers: form.getHeaders(),
      }),
    );

    return (response.data as { id: string }).id;
  }

  private async withRetry<T>(
    fn: () => Promise<T>,
    maxRetries = 3,
  ): Promise<T> {
    let lastError: Error = new Error('Unknown error');
    const delays = [1000, 2000, 4000];

    for (let attempt = 0; attempt < maxRetries; attempt++) {
      try {
        return await fn();
      } catch (error) {
        lastError = error instanceof Error ? error : new Error(String(error));
        this.logger.warn(
          `WhatsApp API attempt ${attempt + 1}/${maxRetries} failed: ${lastError.message}`,
        );
        if (attempt < maxRetries - 1) {
          await this.sleep(delays[attempt]);
        }
      }
    }

    throw lastError;
  }

  private sleep(ms: number): Promise<void> {
    return new Promise((resolve) => setTimeout(resolve, ms));
  }
}
