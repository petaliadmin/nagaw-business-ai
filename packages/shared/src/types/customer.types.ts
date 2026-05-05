export interface CustomerSummary {
  id: string;
  name: string;
  phone?: string;
  email?: string;
  totalInvoiced: number;
  totalPaid: number;
  currency: string;
}
