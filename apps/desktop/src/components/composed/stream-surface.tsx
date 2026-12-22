import { Minus } from 'lucide-react';
import { useTranslation } from 'react-i18next';
import type { RemoteWindow } from '@/domain/window/remote-window';
import { appIconFor } from '@/components/composed/app-glyph';
import { StatusDot } from '@/components/composed/status-dot';
import { StreamPreview } from '@/components/composed/stream-preview';

/**
 * Moldura da janela remota transmitida: barra de título no estilo macOS,
 * aviso de minimizada e a superfície de pré-visualização (no motor real,
 * aqui entra o vídeo decodificado pelo Moonlight).
 */
export function StreamSurface({ window }: { window: RemoteWindow }) {
  const { t } = useTranslation();
  const AppIcon = appIconFor(window.appKind);

  return (
    <div className="overflow-hidden rounded-xl border border-line bg-void">
      {/* Grade de 3 colunas: mantém o título centralizado mesmo com o selo "ao vivo" à direita. */}
      <div className="grid h-9 grid-cols-[1fr_auto_1fr] items-center gap-2 border-b border-line bg-raised px-3">
        <span className="flex items-center gap-1.5" aria-hidden="true">
          <span className="size-2 rounded-full bg-line-strong" />
          <span className="size-2 rounded-full bg-line-strong" />
          <span className="size-2 rounded-full bg-line-strong" />
        </span>
        <div className="flex min-w-0 items-center gap-2">
          <AppIcon className="size-3.5 shrink-0 text-ink-muted" strokeWidth={1.75} />
          <span className="truncate text-xs font-medium text-ink-soft" title={window.title}>
            {window.title}
          </span>
        </div>
        <span className="flex items-center justify-end gap-1.5">
          <StatusDot tone="hermes" pulse className="size-1.5" />
          <span className="hidden whitespace-nowrap font-mono text-[9px] uppercase tracking-[0.08em] text-hermes-soft sm:inline">
            {t('streams.liveLabel')}
          </span>
        </span>
      </div>

      {window.state === 'minimized' && (
        <div className="flex items-center gap-2 border-b border-warn/20 bg-warn/10 px-3 py-1.5 text-xs text-warn">
          <Minus className="size-3.5 shrink-0" aria-hidden="true" />
          <span>{t('streams.minimizeHint')}</span>
        </div>
      )}

      <StreamPreview window={window} />
    </div>
  );
}
