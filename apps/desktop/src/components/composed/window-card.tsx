import { useState } from 'react';
import { Crosshair, Eye, Minus, MonitorPlay, Square, X } from 'lucide-react';
import { useTranslation } from 'react-i18next';
import type { RemoteWindow, WindowControlAction } from '@/domain/window/remote-window';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card } from '@/components/ui/card';
import { Tooltip, TooltipContent, TooltipTrigger } from '@/components/ui/tooltip';
import { AppGlyph } from '@/components/composed/app-glyph';
import { ConfirmDialog } from '@/components/composed/confirm-dialog';
import { StatusDot } from '@/components/composed/status-dot';
import { cn } from '@/lib/utils';

/** Card de janela remota no catálogo: estado, abrir fluxo e controles. */
export function WindowCard({
  window,
  streaming,
  onOpen,
  onControl,
  onViewStream,
}: {
  window: RemoteWindow;
  streaming: boolean;
  onOpen: () => void;
  onControl: (action: WindowControlAction) => void;
  onViewStream: () => void;
}) {
  const { t } = useTranslation();
  const [confirmClose, setConfirmClose] = useState(false);
  const minimized = window.state === 'minimized';

  return (
    <Card className="flex flex-col p-4 transition-colors duration-150 hover:border-line-strong">
      <div className="flex items-start gap-3">
        <AppGlyph kind={window.appKind} />
        <div className="min-w-0 flex-1">
          <h3 className="truncate text-[15px] font-semibold leading-snug text-ink" title={window.title}>
            {window.title}
          </h3>
          <p className="mt-0.5 truncate text-xs text-ink-muted">
            {window.appName} ·{' '}
            <span className="font-mono tabular">
              {window.bounds.width}×{window.bounds.height}
            </span>
          </p>
          <div className="mt-2 flex flex-wrap items-center gap-1.5">
            {window.state === 'focused' && (
              <Badge variant="hermes">
                <StatusDot tone="hermes" className="size-1.5" />
                {t('windows.focused')}
              </Badge>
            )}
            {window.state === 'normal' && <Badge variant="outline">{t('windows.normal')}</Badge>}
            {minimized && <Badge variant="warn">{t('windows.minimized')}</Badge>}
            {streaming && (
              <Badge variant="hermes">
                <StatusDot tone="hermes" pulse className="size-1.5" />
                {t('streams.liveLabel')}
              </Badge>
            )}
          </div>
        </div>
      </div>

      <div className="mt-4 flex items-center gap-1 border-t border-line pt-3">
        {streaming ? (
          <Button variant="secondary" size="sm" onClick={onViewStream}>
            <Eye />
            {t('windows.viewStream')}
          </Button>
        ) : (
          <Button size="sm" onClick={onOpen}>
            <MonitorPlay />
            {t('windows.openWindow')}
          </Button>
        )}

        <div className="ml-auto flex items-center gap-0.5">
          <Tooltip>
            <TooltipTrigger asChild>
              <Button
                variant="ghost"
                size="icon-sm"
                aria-label={t('common.focus')}
                disabled={window.state === 'focused'}
                onClick={() => onControl('focus')}
              >
                <Crosshair />
              </Button>
            </TooltipTrigger>
            <TooltipContent>{t('common.focus')}</TooltipContent>
          </Tooltip>

          <Tooltip>
            <TooltipTrigger asChild>
              <Button
                variant="ghost"
                size="icon-sm"
                aria-label={minimized ? t('common.restore') : t('common.minimize')}
                onClick={() => onControl(minimized ? 'restore' : 'minimize')}
              >
                {minimized ? <Square /> : <Minus />}
              </Button>
            </TooltipTrigger>
            <TooltipContent>{minimized ? t('common.restore') : t('common.minimize')}</TooltipContent>
          </Tooltip>

          <Tooltip>
            <TooltipTrigger asChild>
              <Button
                variant="ghost"
                size="icon-sm"
                aria-label={t('windows.closeWindow')}
                className={cn('hover:bg-bad/15 hover:text-[#fda4af]')}
                onClick={() => setConfirmClose(true)}
              >
                <X />
              </Button>
            </TooltipTrigger>
            <TooltipContent>{t('windows.closeWindow')}</TooltipContent>
          </Tooltip>
        </div>
      </div>

      <ConfirmDialog
        open={confirmClose}
        onOpenChange={setConfirmClose}
        title={t('windows.closeTitle')}
        description={t('windows.closeDescription')}
        confirmLabel={t('windows.closeWindow')}
        onConfirm={() => onControl('close')}
      />
    </Card>
  );
}
