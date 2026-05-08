import type { SupportedLanguage } from '../constants/languages';

export type AIIntent =
  | 'create_invoice'
  | 'create_quote'
  | 'send_invoice'
  | 'send_quote'
  | 'create_customer'
  | 'update_customer'
  | 'payment_received'
  | 'schedule_reminder'
  | 'search_document'
  | 'cancel_action'
  | 'ask_clarification';

export interface AIExtractionResult {
  intent: AIIntent;
  confidence: number;
  language: SupportedLanguage;
  customer_name?: string;
  customer_phone?: string;
  amount?: number;
  currency?: string;
  product_name?: string;
  product_quantity?: number;
  due_date?: string;
  clarification_needed?: string;
  raw_input: string;
}

export interface AIProcessingContext {
  merchantId: string;
  sessionId: string;
  previousMessages?: Array<{ role: 'user' | 'assistant'; content: string }>;
  language: SupportedLanguage;
}
