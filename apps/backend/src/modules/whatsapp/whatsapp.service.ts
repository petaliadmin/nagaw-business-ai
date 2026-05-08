import { Injectable, Logger, UnauthorizedException } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import axios, { AxiosInstance, AxiosError } from 'axios';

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

type TemplateComponent =
  | {
      type: 'body' | 'header';
      parameters: Array<{ type: 'text'; text: string }>;
    }
  | {
      type: 'button';
      sub_type: 'url' | 'quick_reply' | 'copy_code';
      index: string;
      parameters: Array<{ type: 'text' | 'payload'; text?: string; payload?: string }>;
    };

interface WhatsAppTemplateMessage {
  messaging_product: 'whatsapp';
  to: string;
  type: 'template';
  template: {
    name: string;
    language: { code: string };
    components?: TemplateComponent[];
  };
}

@Injectable()
export class WhatsAppService {
  private readonly logger = new Logger(WhatsAppService.name);
  private readonly client: AxiosInstance;
  private readonly apiUrl: string;
  private readonly phoneNumberId: string;
  private readonly webhookVerifyToken: string;

  constructor(private readonly configService: ConfigService) {
    this.apiUrl = this.configService.get<string>(
      'WHATSAPP_API_URL',
      'https://graph.facebook.com/v22.0',
    );
    this.phoneNumberId = this.configService.get<string>('WHATSAPP_PHONE_NUMBER_ID', '');
    this.webhookVerifyToken =
      this.configService.get<string>('WHATSAPP_VERIFY_TOKEN') ??
      this.configService.get<string>('WHATSAPP_WEBHOOK_VERIFY_TOKEN', '');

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
      to: this.normalizeTo(to),
      type: 'text',
      text: { body: message },
    };

    await this.withRetry(() => this.client.post(`/${this.phoneNumberId}/messages`, payload));
  }

  async sendTemplate(
    to: string,
    name: string,
    languageCode: string,
    components?: TemplateComponent[],
  ): Promise<void> {
    const payload: WhatsAppTemplateMessage = {
      messaging_product: 'whatsapp',
      to: this.normalizeTo(to),
      type: 'template',
      template: {
        name,
        language: { code: languageCode },
        ...(components && components.length > 0 ? { components } : {}),
      },
    };

    await this.withRetry(() => this.client.post(`/${this.phoneNumberId}/messages`, payload));
  }

  async sendOtp(to: string, code: string): Promise<void> {
    const name = this.configService.get<string>('WHATSAPP_OTP_TEMPLATE', 'hello_world');
    const lang = this.configService.get<string>('WHATSAPP_OTP_LANG', 'en_US');

    const components: TemplateComponent[] | undefined =
      name === 'hello_world'
        ? undefined
        : [
            { type: 'body', parameters: [{ type: 'text', text: code }] },
            {
              type: 'button',
              sub_type: 'url',
              index: '0',
              parameters: [{ type: 'text', text: code }],
            },
          ];

    await this.sendTemplate(to, name, lang, components);
  }

  private normalizeTo(to: string): string {
    return to.replace(/^\+/, '').replace(/\s+/g, '');
  }

  async sendDocument(to: string, pdfBuffer: Buffer, filename: string): Promise<void> {
    const mediaId = await this.uploadMedia(pdfBuffer, filename);

    const payload: WhatsAppDocumentMessage = {
      messaging_product: 'whatsapp',
      to,
      type: 'document',
      document: { id: mediaId, filename },
    };

    await this.withRetry(() => this.client.post(`/${this.phoneNumberId}/messages`, payload));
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

  private async withRetry<T>(fn: () => Promise<T>, maxRetries = 3): Promise<T> {
    let lastError: Error = new Error('Unknown error');
    const delays = [1000, 2000, 4000];

    for (let attempt = 0; attempt < maxRetries; attempt++) {
      try {
        return await fn();
      } catch (error) {
        lastError = error instanceof Error ? error : new Error(String(error));
        const ax = error as AxiosError<unknown>;
        const detail = ax.response
          ? `status=${ax.response.status} body=${JSON.stringify(ax.response.data)}`
          : lastError.message;
        this.logger.warn(`WhatsApp API attempt ${attempt + 1}/${maxRetries} failed: ${detail}`);
        const status = ax.response?.status;
        if (status && status >= 400 && status < 500 && status !== 429) {
          throw lastError;
        }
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
