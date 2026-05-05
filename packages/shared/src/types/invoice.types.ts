export type InvoiceStatus = 'draft' | 'sent' | 'paid' | 'overdue' | 'cancelled';
export type QuoteStatus = 'draft' | 'sent' | 'accepted' | 'rejected' | 'expired';
export type DocumentChannel = 'whatsapp' | 'email' | 'sms';

export interface InvoiceLineItem {
  productId?: string;
  name: string;
  quantity: number;
  unitPrice: number;
  total: number;
}

export interface InvoiceSummary {
  id: string;
  number: string;
  customerName: string;
  amount: number;
  currency: string;
  status: InvoiceStatus;
  createdAt: string;
  dueDate?: string;
}
