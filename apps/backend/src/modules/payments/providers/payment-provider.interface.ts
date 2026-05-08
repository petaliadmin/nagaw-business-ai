export type PaymentProviderName = 'wave' | 'orange_money' | 'mock';

export interface InitiatePaymentInput {
  paymentId: string;
  invoiceId: string;
  merchantId: string;
  amount: number;
  currency: string;
  customerPhone?: string;
  customerName?: string;
  description?: string;
  metadata?: Record<string, unknown>;
}

export interface InitiatePaymentResult {
  providerReference: string;
  checkoutUrl?: string;
  status: 'pending' | 'processing';
  raw?: Record<string, unknown>;
}

export interface NormalizedWebhookEvent {
  providerReference: string;
  paymentId?: string;
  status: 'succeeded' | 'failed' | 'cancelled' | 'pending';
  amount?: number;
  currency?: string;
  paidAt?: Date;
  failureReason?: string;
  raw: Record<string, unknown>;
}

export interface PaymentProvider {
  readonly name: PaymentProviderName;
  initiate(input: InitiatePaymentInput): Promise<InitiatePaymentResult>;
  verifySignature(rawBody: string, signature: string | undefined): boolean;
  parseWebhook(payload: Record<string, unknown>): NormalizedWebhookEvent;
}
