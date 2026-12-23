import { clsx, type ClassValue } from 'clsx';
import { twMerge } from 'tailwind-merge';

/** Junta classes utilitárias resolvendo conflitos do Tailwind (convenção shadcn/ui). */
export function cn(...inputs: ClassValue[]): string {
  return twMerge(clsx(inputs));
}

const BYTE_UNITS = ['B', 'KB', 'MB', 'GB', 'TB'] as const;

/** Formata bytes de forma legível no idioma atual (ex.: "2,4 MB" em pt-BR). */
export function formatBytes(bytes: number, language: string): string {
  let value = bytes;
  let unitIndex = 0;
  while (value >= 1024 && unitIndex < BYTE_UNITS.length - 1) {
    value /= 1024;
    unitIndex += 1;
  }
  const formatter = new Intl.NumberFormat(language, { maximumFractionDigits: value >= 100 || unitIndex === 0 ? 0 : 1 });
  return `${formatter.format(value)} ${BYTE_UNITS[unitIndex]}`;
}

/** Formata uma data/hora curta para o histórico (HH:mm). */
export function formatTime(date: Date, language: string): string {
  return new Intl.DateTimeFormat(language, { hour: '2-digit', minute: '2-digit' }).format(date);
}

/** Detecta se está rodando no macOS (navegador desktop ou WebView do app Hermes). */
export function isMacOS(): boolean {
  if (typeof navigator === 'undefined') return false;
  const platform = navigator.platform ?? '';
  const ua = navigator.userAgent ?? '';
  return /Mac|iPad|iPhone/.test(platform) || /Macintosh/.test(ua);
}

/** Detecta se está rodando em ambiente cliente (não macOS). */
export function isClientPlatform(): boolean {
  return !isMacOS();
}
