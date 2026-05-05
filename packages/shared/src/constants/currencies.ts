export const SUPPORTED_CURRENCIES = ['XOF', 'XAF', 'GNF', 'MRU'] as const;
export type SupportedCurrency = (typeof SUPPORTED_CURRENCIES)[number];

export const CURRENCY_CONFIG: Record<SupportedCurrency, { symbol: string; decimals: number; locale: string }> = {
  XOF: { symbol: 'FCFA', decimals: 0, locale: 'fr-SN' },
  XAF: { symbol: 'FCFA', decimals: 0, locale: 'fr-CM' },
  GNF: { symbol: 'GNF', decimals: 0, locale: 'fr-GN' },
  MRU: { symbol: 'MRU', decimals: 2, locale: 'fr-MR' },
};

export const DEFAULT_CURRENCY: SupportedCurrency = 'XOF';
