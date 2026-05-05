import { CURRENCY_CONFIG, SupportedCurrency } from '../constants/currencies';

export function formatCurrency(amount: number, currency: SupportedCurrency = 'XOF'): string {
  const config = CURRENCY_CONFIG[currency];
  return new Intl.NumberFormat(config.locale, {
    style: 'decimal',
    minimumFractionDigits: config.decimals,
    maximumFractionDigits: config.decimals,
  }).format(amount) + ' ' + config.symbol;
}

export function formatInvoiceNumber(sequence: number, prefix = 'FAC'): string {
  return `${prefix}-${new Date().getFullYear()}-${String(sequence).padStart(5, '0')}`;
}

export function formatQuoteNumber(sequence: number, prefix = 'DEV'): string {
  return `${prefix}-${new Date().getFullYear()}-${String(sequence).padStart(5, '0')}`;
}

export function normalizePhoneNumber(phone: string): string {
  const digits = phone.replace(/\D/g, '');
  if (digits.startsWith('221') && digits.length === 12) return `+${digits}`;
  if (digits.length === 9 && !digits.startsWith('0')) return `+221${digits}`;
  return `+${digits}`;
}
