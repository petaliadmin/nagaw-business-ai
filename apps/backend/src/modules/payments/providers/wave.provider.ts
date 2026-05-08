import { Injectable, Logger, ServiceUnavailableException } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { createHmac, timingSafeEqual } from 'crypto';
import axios, { AxiosError, AxiosInstance } from 'axios';
import {
  InitiatePaymentInput,
  InitiatePaymentResult,
  NormalizedWebhookEvent,
  PaymentProvider,
} from './payment-provider.interface';

interface WaveCheckoutResponse {
  id: string;
  wave_launch_url?: string;
  payment_status?: string;
}

interface WaveWebhookPayload {
  type?: string;
  data?: {
    id?: string;
    client_reference?: string;
    payment_status?: string;
    amount?: string | number;
    currency?: string;
    when_completed?: string;
  };
}

@Injectable()
export class WaveProvider implements PaymentProvider {
  readonly name = 'wave' as const;
  private readonly logger = new Logger(WaveProvider.name);
  private readonly http: AxiosInstance;
  private readonly webhookSecret: string;
  private readonly webhookBase: string;

  constructor(private readonly config: ConfigService) {
    const apiUrl = this.config.get<string>('payments.wave.apiUrl') ?? '';
    const apiKey = this.config.get<string>('payments.wave.apiKey') ?? '';
    this.webhookSecret = this.config.get<string>('payments.wave.webhookSecret') ?? '';
    this.webhookBase = this.config.get<string>('payments.webhookBaseUrl') ?? '';

    this.http = axios.create({
      baseURL: apiUrl,
      headers: {
        Authorization: `Bearer ${apiKey}`,
        'Content-Type': 'application/json',
      },
      timeout: 15_000,
    });
  }

  async initiate(input: InitiatePaymentInput): Promise<InitiatePaymentResult> {
    try {
      const { data } = await this.http.post<WaveCheckoutResponse>('/checkout/sessions', {
        amount: String(input.amount),
        currency: input.currency,
        client_reference: input.paymentId,
        success_url: `${this.webhookBase}/wave/success`,
        error_url: `${this.webhookBase}/wave/error`,
      });
      return {
        providerReference: data.id,
        checkoutUrl: data.wave_launch_url,
        status: 'pending',
        raw: data as unknown as Record<string, unknown>,
      };
    } catch (err) {
      const ax = err as AxiosError<{ message?: string }>;
      this.logger.error(`Wave initiate failed: ${ax.response?.data?.message ?? ax.message}`);
      throw new ServiceUnavailableException('Wave payment initiation failed');
    }
  }

  verifySignature(rawBody: string, signature: string | undefined): boolean {
    if (!this.webhookSecret) return true;
    if (!signature) return false;

    const expected = createHmac('sha256', this.webhookSecret).update(rawBody).digest('hex');
    try {
      const a = Buffer.from(expected, 'hex');
      const b = Buffer.from(signature.replace(/^sha256=/, ''), 'hex');
      if (a.length !== b.length) return false;
      return timingSafeEqual(a, b);
    } catch {
      return false;
    }
  }

  parseWebhook(payload: Record<string, unknown>): NormalizedWebhookEvent {
    const p = payload as WaveWebhookPayload;
    const data = p.data ?? {};
    const status = this.mapStatus(data.payment_status);
    const amount = data.amount !== undefined ? Number(data.amount) : undefined;

    return {
      providerReference: data.id ?? '',
      paymentId: data.client_reference,
      status,
      amount,
      currency: data.currency,
      paidAt: data.when_completed ? new Date(data.when_completed) : undefined,
      raw: payload,
    };
  }

  private mapStatus(s?: string): NormalizedWebhookEvent['status'] {
    switch (s) {
      case 'succeeded':
      case 'success':
        return 'succeeded';
      case 'failed':
        return 'failed';
      case 'cancelled':
      case 'canceled':
        return 'cancelled';
      default:
        return 'pending';
    }
  }
}
