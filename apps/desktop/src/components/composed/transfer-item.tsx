import { ArrowDownLeft, ArrowUpRight } from 'lucide-react';
import { useTranslation } from 'react-i18next';
import type { FileTransfer, TransferState } from '@/domain/transfer/file-transfer';
import { Badge } from '@/components/ui/badge';
import { Card } from '@/components/ui/card';
import { Progress } from '@/components/ui/progress';
import { FileIcon } from '@/components/composed/file-icon';
import { normalizeLanguage } from '@/lib/i18n';
import { formatBytes, formatTime } from '@/lib/utils';

export type TransferBadgeVariant = 'neutral' | 'hermes' | 'ok' | 'warn' | 'bad';

/** Rótulo e cor de cada estado da máquina de transferência (usado em listas e no Share). */
export function transferStateMeta(state: TransferState): {
  variant: TransferBadgeVariant;
  labelKey: string;
} {
  switch (state) {
    case 'offered':
      return { variant: 'warn', labelKey: 'transfers.stateOffered' };
    case 'accepted':
      return { variant: 'hermes', labelKey: 'transfers.stateAccepted' };
    case 'declined':
      return { variant: 'neutral', labelKey: 'transfers.stateDeclined' };
    case 'transferring':
      return { variant: 'hermes', labelKey: 'transfers.stateTransferring' };
    case 'completed':
      return { variant: 'ok', labelKey: 'transfers.stateCompleted' };
    case 'failed':
      return { variant: 'bad', labelKey: 'transfers.stateFailed' };
  }
}

/** Linha do histórico de transferências (tela Transferências). */
export function TransferItem({ transfer }: { transfer: FileTransfer }) {
  const { t, i18n } = useTranslation();
  const language = normalizeLanguage(i18n.language);
  const outgoing = transfer.direction === 'outgoing';
  const DirectionIcon = outgoing ? ArrowUpRight : ArrowDownLeft;
  const meta = transferStateMeta(transfer.state);

  return (
    <Card className="flex flex-col gap-3 p-4 sm:flex-row sm:items-center">
      <div className="flex min-w-0 flex-1 items-center gap-3">
        <FileIcon name={transfer.file.name} />
        <div className="min-w-0 flex-1">
          <p className="truncate text-sm font-semibold text-ink" title={transfer.file.name}>
            {transfer.file.name}
          </p>
          <p className="mt-1 flex flex-wrap items-center gap-x-1.5 gap-y-0.5 text-xs text-ink-muted">
            <span className="inline-flex items-center gap-1">
              <DirectionIcon className="size-3.5" aria-hidden="true" />
              {outgoing ? t('transfers.outgoing') : t('transfers.incoming')}
            </span>
            <span aria-hidden="true">·</span>
            <span className="truncate">{transfer.peerName}</span>
            <span aria-hidden="true">·</span>
            <span className="tabular">{formatBytes(transfer.file.sizeBytes, language)}</span>
            <span aria-hidden="true">·</span>
            <span className="tabular">{formatTime(new Date(transfer.createdAt), language)}</span>
          </p>
          {transfer.state === 'transferring' && (
            <div className="mt-2 flex items-center gap-3">
              <Progress
                value={transfer.progress}
                className="max-w-[220px]"
                aria-label={t('share.progressLabel', { progress: transfer.progress })}
              />
              <span className="font-mono text-[11px] tabular text-hermes-soft">
                {t('transfers.progressPercent', { progress: transfer.progress })}
              </span>
            </div>
          )}
        </div>
      </div>

      <div className="flex shrink-0 items-center sm:pl-2">
        <Badge variant={meta.variant}>{t(meta.labelKey)}</Badge>
      </div>
    </Card>
  );
}
