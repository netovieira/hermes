import i18n from 'i18next';
import { initReactI18next } from 'react-i18next';
import LanguageDetector from 'i18next-browser-languagedetector';
import ptBR from '@/locales/pt-BR';
import en from '@/locales/en';
import es from '@/locales/es';

/** Idiomas suportados pelo Hermes. */
export const SUPPORTED_LANGUAGES = ['pt-BR', 'en', 'es'] as const;
export type SupportedLanguage = (typeof SUPPORTED_LANGUAGES)[number];

/** Nome de cada idioma no próprio idioma (para o seletor). */
export const LANGUAGE_LABELS: Record<SupportedLanguage, string> = {
  'pt-BR': 'Português (Brasil)',
  en: 'English',
  es: 'Español',
};

/** Código curto exibido no seletor. */
export const LANGUAGE_SHORT: Record<SupportedLanguage, string> = {
  'pt-BR': 'PT',
  en: 'EN',
  es: 'ES',
};

/** Normaliza o idioma detectado (ex.: "pt", "pt-PT", "en-US") para um dos suportados. */
export function normalizeLanguage(language: string | undefined): SupportedLanguage {
  const lower = (language ?? '').toLowerCase();
  if (lower.startsWith('en')) return 'en';
  if (lower.startsWith('es')) return 'es';
  return 'pt-BR';
}

/**
 * Detecta o idioma (localStorage → navegador), com pt-BR como fallback.
 * A escolha manual fica em `localStorage['hermes.language']`.
 */
void i18n
  .use(LanguageDetector)
  .use(initReactI18next)
  .init({
    resources: {
      'pt-BR': { translation: ptBR },
      en: { translation: en },
      es: { translation: es },
    },
    fallbackLng: 'pt-BR',
    supportedLngs: SUPPORTED_LANGUAGES,
    // Sem `nonExplicitSupportedLngs`: com ele o i18next reduz "pt-BR" a "pt" e
    // rejeita o recurso registrado como "pt-BR". O detector já entrega o código
    // completo e o fallback cobre variantes ("pt", "pt-PT", "en-US").
    // Recursos já estão em memória: inicializa de forma síncrona para o primeiro
    // render não exibir chaves sem tradução.
    initAsync: false,
    interpolation: { escapeValue: false },
    react: { useSuspense: false },
    detection: {
      order: ['localStorage', 'navigator'],
      lookupLocalStorage: 'hermes.language',
      caches: ['localStorage'],
    },
  });

// Mantém o atributo lang do documento coerente com o idioma ativo (leitores de tela).
if (typeof document !== 'undefined') {
  const applyDocumentLanguage = (language: string | undefined) => {
    document.documentElement.lang = normalizeLanguage(language);
  };
  applyDocumentLanguage(i18n.language);
  i18n.on('languageChanged', applyDocumentLanguage);
}

export default i18n;
