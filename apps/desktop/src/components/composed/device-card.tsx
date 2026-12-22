import { Clipboard, FolderUp, Layers, Laptop, Loader2, Unplug } from 'lucide-react';
import { useTranslation } from 'react-i18next';
import { canAcceptSessions, type Device } from '@/domain/discovery/device';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card } from '@/components/ui/card';
import { StatusDot } from '@/components/composed/status-dot';
import { cn } from '@/lib/utils';

/** Card do Mac encontrado na rede: identidade, capacidades e ação de conectar. */
export function DeviceCard({
  device,
  connected,
  connecting,
  onConnect,
  onDisconnect,
}: {
  device: Device;
  connected: boolean;
  connecting: boolean;
  onConnect: () => void;
  onDisconnect: () => void;
}) {
  const { t } = useTranslation();
  const ready = canAcceptSessions(device);

  return (
    <Card
      className={cn(
        'p-5 transition-colors duration-200',
        connected && 'border-hermes/35 bg-surface ring-1 ring-hermes/10',
      )}
    >
      <div className="flex items-start gap-4">
        <span
          className="grid size-11 shrink-0 place-items-center rounded-xl border border-hermes/25 bg-hermes-night text-hermes-soft"
          aria-hidden="true"
        >
          <Laptop className="size-5" strokeWidth={1.75} />
        </span>
        <div className="min-w-0 flex-1">
          <div className="flex flex-wrap items-center gap-x-2 gap-y-1">
            <h3 className="truncate font-display text-base font-semibold tracking-tight text-ink">
              {device.name}
            </h3>
            <Badge variant="ok">
              <StatusDot tone="ok" className="size-1.5" />
              {t('common.online')}
            </Badge>
          </div>
          <p className="mt-1 font-mono text-xs tabular text-ink-muted">
            {device.endpoint.host}:{device.endpoint.port} · macOS
          </p>

          {/* Capacidades anunciadas pelo servidor no handshake */}
          <div className="mt-3 flex flex-wrap items-center gap-1.5" aria-label={t('devices.capabilities')}>
            {device.capabilities.multiWindow && (
              <Badge variant="outline">
                <Layers />
                {t('devices.capMultiWindow')}
              </Badge>
            )}
            {device.capabilities.clipboardText && (
              <Badge variant="outline">
                <Clipboard />
                {t('devices.capClipboard')}
              </Badge>
            )}
            {device.capabilities.fileTransfer && (
              <Badge variant="outline">
                <FolderUp />
                {t('devices.capFiles')}
              </Badge>
            )}
          </div>
        </div>
      </div>

      <div className="mt-4 flex flex-wrap items-center justify-between gap-3 border-t border-line pt-4">
        <p className="flex min-w-0 items-center gap-2 text-[13px] text-ink-soft">
          {connecting ? (
            <>
              <StatusDot tone="hermes" pulse />
              <span className="truncate">{t('devices.connectingTo', { name: device.name })}</span>
            </>
          ) : connected ? (
            <>
              <StatusDot tone="ok" pulse />
              <span className="truncate">{t('devices.connectedTo', { name: device.name })}</span>
            </>
          ) : !ready ? (
            <>
              <StatusDot tone="warn" />
              <span className="truncate text-warn">{t('devices.permissionsPending')}</span>
            </>
          ) : (
            <>
              <StatusDot tone="muted" />
              <span className="truncate text-ink-muted">{t('devices.serverFound')}</span>
            </>
          )}
        </p>

        {connected ? (
          <Button variant="secondary" size="sm" onClick={onDisconnect}>
            <Unplug />
            {t('devices.disconnect')}
          </Button>
        ) : (
          <Button size="sm" onClick={onConnect} disabled={connecting || !ready}>
            {connecting && <Loader2 className="animate-spin" />}
            {connecting ? t('common.connecting') : t('devices.connect')}
          </Button>
        )}
      </div>
    </Card>
  );
}
