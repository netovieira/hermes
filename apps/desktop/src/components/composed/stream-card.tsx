import { useState } from 'react';
import { Crosshair, Minus, Square, X } from 'lucide-react';
import { useTranslation } from 'react-i18next';
import type { StreamTelemetry } from '@/application/engine';
import { capturePixelSize, type RemoteWindow, type WindowControlAction } from '@/domain/window/remote-window';
import { Button } from '@/components/ui/button';
import { Card } from '@/components/ui/card';
import { Tooltip, TooltipContent, TooltipTrigger } from '@/components/ui/tooltip';
import { ConfirmDialog } from '@/components/composed/confirm-dialog';
import { StreamSurface } from '@/components/composed/stream-surface';

/** Métrica de telemetria (mono, tabular) — FPS, latência, resolução. */
function Telemetry({ label, value }: { label: string; value: string }) {
  return (
    <div className="flex flex-col gap-0.5">
      <span className="label-mono text-[10px]">{label}</span>
      <span className="font-mono text-[13px] tabular text-ink">{value}</span>
    </div>
  );
}

/**
 * Janela em execução: superfície do fluxo + telemetria + controles que voltam
 * para a janela no Mac (focar, minimizar/restaurar, fechar).
 */
export function StreamCard({
  window,
  telemetry,
  onControl,
}: {
  window: RemoteWindow;
  telemetry?: StreamTelemetry;
  onControl: (action: WindowControlAction) => void;
}) {
  const { t } = useTranslation();
  const [confirmClose, setConfirmClose] = useState(false);
  const minimized = window.state === 'minimized';
  const pixels = capturePixelSize(window.bounds);

  return (
    <Card className="p-3 animate-fade-up sm:p-4">
      <StreamSurface window={window} />

      <div className="mt-3 flex flex-wrap items-center gap-x-5 gap-y-3 px-0.5">
        <Telemetry label={t('streams.fps')} value={telemetry ? String(telemetry.fps) : '—'} />
        <Telemetry
          label={t('streams.latency')}
          value={telemetry ? `${telemetry.latencyMs} ms` : '—'}
        />
        <Telemetry
          label={t('streams.resolution')}
          value={`${pixels.width}×${pixels.height}`}
        />

        <div className="ml-auto flex items-center gap-1">
          <Tooltip>
            <TooltipTrigger asChild>
              <Button
                variant="ghost"
                size="icon"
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
                size="icon"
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
                size="icon"
                aria-label={t('windows.closeWindow')}
                className="hover:bg-bad/15 hover:text-[#fda4af]"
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
