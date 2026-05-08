import { Injectable, Logger } from '@nestjs/common';
import { randomUUID } from 'crypto';
import {
  InitiatePaymentInput,
  InitiatePaymentResult,
  NormalizedWebhookEvent,
  PaymentProvider,
} from './payment-provider.interface';

@Injectable()
export class MockPaymentProvider implements PaymentProvider {
  readonly name = 'mock' as const;
  private readonly logger = new Logger(MockPaymentProvider.name);

  initiate(input: InitiatePaymentInput): Promise<InitiatePaymentResult> {
    const reference = `mock_${randomUUID()}`;
    this.logger.log(
      `Mock initiate: payment=${input.paymentId} amount=${input.amount} ${input.currency}`,
    );
    return Promise.resolve({
      providerReference: reference,
      checkoutUrl: `https://mock.local/checkout/${reference}`,
      status: 'pending',
      raw: { mock: true, reference },
    });
  }

  verifySignature(): boolean {
    return true;
  }

  parseWebhook(payload: Record<string, unknown>): NormalizedWebhookEvent {
    const p = payload as {
      providerReference?: string;
      paymentId?: string;
      status?: NormalizedWebhookEvent['status'];
      amount?: number;
      currency?: string;
    };
    return {
      providerReference: p.providerReference ?? '',
      paymentId: p.paymentId,
      status: p.status ?? 'succeeded',
      amount: p.amount,
      currency: p.currency,
      paidAt: new Date(),
      raw: payload,
    };
  }
}
