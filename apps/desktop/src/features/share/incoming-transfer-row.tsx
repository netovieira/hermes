import { Download, X } from 'lucide-react';
import { useTranslation } from 'react-i18next';
import type { FileTransfer } from '@/domain/transfer/file-transfer';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Progress } from '@/components/ui/progress';
import { FileIcon } from '@/components/composed/file-icon';
import { transferStateMeta } from '@/components/composed/transfer-item';
import { normalizeLanguage } from '@/lib/i18n';
import { formatBytes } from '@/lib/utils';

/**
 * Pedido de recebimento. Em `offered`, exige uma escolha explícita: nada é
 * baixado antes de "Aceitar e baixar"; "Recusar" encerra sem transferir bytes.
 */
export function IncomingTransferRow({
  transfer,
  onRespond,
}: {
  transfer: FileTransfer;
  onRespond: (accept: boolean) => void;
}) {
  const { t, i18n } = useTranslation();
  const language = normalizeLanguage(i18n.language);
  const size = formatBytes(transfer.file.sizeBytes, language);
  const percent = Math.round(transfer.progress);

  if (transfer.state === 'offered') {
    return (
      <li className="rounded-xl border border-hermes/30 bg-hermes/5 p-4">
        <div className="flex items-start gap-3">
          <FileIcon name={transfer.file.name} />
          <div className="min-w-0 flex-1">
            <p className="text-sm leading-snug text-ink">
              {t('share.incomingFrom', { name: transfer.peerName, file: transfer.file.name })}
            </p>
            <p className="mt-1 font-mono text-[11px] text-ink-muted">
              {t('share.incomingSize', { size })}
            </p>
          </div>
        </div>
        <div className="mt-4 flex flex-wrap items-center gap-2">
          <Button size="sm" onClick={() => onRespond(true)}>
            <Download />
            {t('share.acceptAndDownload')}
          </Button>
          <Button variant="danger" size="sm" onClick={() => onRespond(false)}>
            <X />
            {t('share.declineTransfer')}
          </Button>
        </div>
      </li>
    );
  }

  const meta = transferStateMeta(transfer.state);
  return (
    <li className="rounded-xl border border-line bg-raised/50 p-4">
      <div className="flex items-center gap-3">
        <FileIcon name={transfer.file.name} />
        <div className="min-w-0 flex-1">
          <p className="truncate text-sm font-medium text-ink" title={transfer.file.name}>
            {transfer.file.name}
          </p>
          <p className="mt-0.5 truncate text-xs text-ink-muted">
            {transfer.peerName} · <span className="tabular">{size}</span>
          </p>
        </div>
        <Badge variant={meta.variant}>{t(meta.labelKey)}</Badge>
      </div>

      {transfer.state === 'transferring' && (
        <div className="mt-3 flex items-center gap-3">
          <Progress
            value={percent}
            aria-label={t('share.progressLabel', { progress: percent })}
          />
          <span className="font-mono text-[11px] tabular text-hermes-soft">{percent}%</span>
        </div>
      )}

      {transfer.state === 'declined' && (
        <p className="mt-2 text-xs text-ink-muted">{t('share.declined')}</p>
      )}
    </li>
  );
}
