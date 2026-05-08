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

interface OmTokenResponse {
  access_token: string;
  expires_in: number;
}

interface OmInitResponse {
  pay_token?: string;
  payment_url?: string;
  notif_token?: string;
  status?: string;
}

interface OmWebhookPayload {
  status?: string;
  txnid?: string;
  pay_token?: string;
  order_id?: string;
  amount?: string | number;
  currency?: string;
  when?: string;
  message?: string;
}

@Injectable()
export class OrangeMoneyProvider implements PaymentProvider {
  readonly name = 'orange_money' as const;
  private readonly logger = new Logger(OrangeMoneyProvider.name);
  private readonly http: AxiosInstance;
  private readonly clientId: string;
  private readonly clientSecret: string;
  private readonly merchantKey: string;
  private readonly webhookSecret: string;
  private readonly webhookBase: string;

  private cachedToken: { token: string; expiresAt: number } | null = null;

  constructor(private readonly config: ConfigService) {
    const apiUrl = this.config.get<string>('payments.orangeMoney.apiUrl') ?? '';
    this.clientId = this.config.get<string>('payments.orangeMoney.clientId') ?? '';
    this.clientSecret = this.config.get<string>('payments.orangeMoney.clientSecret') ?? '';
    this.merchantKey = this.config.get<string>('payments.orangeMoney.merchantKey') ?? '';
    this.webhookSecret = this.config.get<string>('payments.orangeMoney.webhookSecret') ?? '';
    this.webhookBase = this.config.get<string>('payments.webhookBaseUrl') ?? '';

    this.http = axios.create({
      baseURL: apiUrl,
      timeout: 15_000,
    });
  }

  async initiate(input: InitiatePaymentInput): Promise<InitiatePaymentResult> {
    try {
      const token = await this.getToken();
      const { data } = await this.http.post<OmInitResponse>(
        '/webpayment',
        {
          merchant_key: this.merchantKey,
          currency: input.currency,
          order_id: input.paymentId,
          amount: input.amount,
          return_url: `${this.webhookBase}/orange_money/return`,
          cancel_url: `${this.webhookBase}/orange_money/cancel`,
          notif_url: `${this.webhookBase}/orange_money`,
          lang: 'fr',
          reference: input.description ?? `INV-${input.invoiceId}`,
        },
        { headers: { Authorization: `Bearer ${token}` } },
      );

      return {
        providerReference: data.pay_token ?? input.paymentId,
        checkoutUrl: data.payment_url,
        status: 'pending',
        raw: data as unknown as Record<string, unknown>,
      };
    } catch (err) {
      const ax = err as AxiosError<{ message?: string }>;
      this.logger.error(
        `Orange Money initiate failed: ${ax.response?.data?.message ?? ax.message}`,
      );
      throw new ServiceUnavailableException('Orange Money payment initiation failed');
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
    const p = payload as OmWebhookPayload;
    const status = this.mapStatus(p.status);
    const amount = p.amount !== undefined ? Number(p.amount) : undefined;

    return {
      providerReference: p.pay_token ?? p.txnid ?? '',
      paymentId: p.order_id,
      status,
      amount,
      currency: p.currency,
      paidAt: p.when ? new Date(p.when) : undefined,
      failureReason: status === 'failed' ? p.message : undefined,
      raw: payload,
    };
  }

  private async getToken(): Promise<string> {
    if (this.cachedToken && Date.now() < this.cachedToken.expiresAt) {
      return this.cachedToken.token;
    }
    const basic = Buffer.from(`${this.clientId}:${this.clientSecret}`).toString('base64');
    const { data } = await this.http.post<OmTokenResponse>(
      '/oauth/v3/token',
      'grant_type=client_credentials',
      {
        headers: {
          Authorization: `Basic ${basic}`,
          'Content-Type': 'application/x-www-form-urlencoded',
        },
      },
    );
    this.cachedToken = {
      token: data.access_token,
      expiresAt: Date.now() + (data.expires_in - 30) * 1000,
    };
    return data.access_token;
  }

  private mapStatus(s?: string): NormalizedWebhookEvent['status'] {
    const v = (s ?? '').toUpperCase();
    if (v === 'SUCCESS' || v === 'SUCCESSFULL') return 'succeeded';
    if (v === 'FAILED' || v === 'EXPIRED') return 'failed';
    if (v === 'CANCELLED' || v === 'CANCELED') return 'cancelled';
    return 'pending';
  }
}
