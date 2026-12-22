/**
 * Contexto delimitado: Clipboard.
 * Política de compartilhamento e proteção contra eco (loop) entre os dois lados.
 * Implementação de transporte entra na Fase 3; aqui vivem as regras puras.
 */

export type ClipboardKind = 'text' | 'image';

export interface ClipboardPolicy {
  enabled: boolean;
  text: boolean;
  image: boolean;
}

export const DEFAULT_CLIPBOARD_POLICY: ClipboardPolicy = {
  enabled: true,
  text: true,
  image: false,
};

export interface ClipboardEntry {
  kind: ClipboardKind;
  /** Impressão digital do conteúdo (hash) usada para detectar eco. */
  digest: string;
  origin: 'local' | 'remote';
  timestamp: number;
}

/** A política permite sincronizar esse tipo de conteúdo agora? */
export function canSyncClipboard(policy: ClipboardPolicy, kind: ClipboardKind): boolean {
  if (!policy.enabled) return false;
  return kind === 'text' ? policy.text : policy.image;
}

/**
 * Guarda contra loop de eco: quando um lado recebe uma cópia vinda do outro e a
 * coloca na área de transferência local, o observador local veria essa mudança
 * e a reenviaria de volta. O guard lembra o último conteúdo propagado e recusa
 * reenviar exatamente o mesmo conteúdo.
 */
export class ClipboardLoopGuard {
  private lastDigest: string | null = null;

  shouldPropagate(entry: ClipboardEntry): boolean {
    if (entry.digest === this.lastDigest) {
      return false;
    }
    this.lastDigest = entry.digest;
    return true;
  }

  /** Limpa a memória (ex.: ao desligar e religar o clipboard compartilhado). */
  reset(): void {
    this.lastDigest = null;
  }
}
