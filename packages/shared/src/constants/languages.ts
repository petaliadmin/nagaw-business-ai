export const SUPPORTED_LANGUAGES = ['fr', 'wo'] as const;
export type SupportedLanguage = (typeof SUPPORTED_LANGUAGES)[number];

export const LANGUAGE_NAMES: Record<SupportedLanguage, string> = {
  fr: 'Français',
  wo: 'Wolof',
};

export const DEFAULT_LANGUAGE: SupportedLanguage = 'fr';
