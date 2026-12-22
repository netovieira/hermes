import { CheckCircle2, RotateCcw, ShieldCheck, XCircle } from 'lucide-react';
import { useTranslation } from 'react-i18next';
import { transferredBytes, type FileTransfer } from '@/domain/transfer/file-transfer';
import { Button } from '@/components/ui/button';
import { Card } from '@/components/ui/card';
import { Progress } from '@/components/ui/progress';
import { FileIcon } from '@/components/composed/file-icon';
import { StatusDot } from '@/components/composed/status-dot';
import { TransferIllustration } from '@/components/brand/hermes-brand';
import { normalizeLanguage } from '@/lib/i18n';
import { formatBytes } from '@/lib/utils';

/** Painel de acompanhamento da oferta enviada (aguardando aceite → progresso → fim). */
export function OutgoingPanel({ transfer, onReset }: { transfer: FileTransfer; onReset: () => void }) {
  const { t, i18n } = useTranslation();
  const language = normalizeLanguage(i18n.language);
  const size = formatBytes(transfer.file.sizeBytes, language);
  const percent = Math.round(transfer.progress);
  const inFlight =
    transfer.state === 'offered' || transfer.state === 'accepted' || transfer.state === 'transferring';

  return (
    <Card className="p-5 animate-fade-up sm:p-6">
      <div className="flex items-center gap-3">
        <FileIcon name={transfer.file.name} />
        <div className="min-w-0">
          <p className="truncate text-sm font-semibold text-ink" title={transfer.file.name}>
            {transfer.file.name}
          </p>
          <p className="mt-0.5 text-xs text-ink-muted">
            {size} · {transfer.peerName}
          </p>
        </div>
      </div>

      <div className="mt-5">
        {inFlight ? (
          <div className="flex flex-col items-center rounded-xl border border-dashed border-line bg-void/40 px-5 py-6 text-center">
            <TransferIllustration className="w-full max-w-[220px]" />

            {transfer.state === 'offered' && (
              <>
                <p className="mt-2 flex items-center justify-center gap-2 text-sm font-medium text-ink">
                  <StatusDot tone="warn" pulse />
                  {t('share.waitingAcceptance', { name: transfer.peerName })}
                </p>
                <p className="mt-2 flex items-center gap-1.5 text-xs text-ink-muted">
                  <ShieldCheck className="size-3.5 shrink-0 text-ok" aria-hidden="true" />
                  {t('share.acceptRequired')}
                </p>
              </>
            )}

            {transfer.state === 'accepted' && (
              <p className="mt-2 text-sm font-medium text-ink">
                {t('share.acceptedAt', { name: transfer.peerName })}
              </p>
            )}

            {transfer.state === 'transferring' && (
              <div className="mt-2 w-full max-w-sm">
                <div className="flex items-baseline justify-between gap-3 text-sm">
                  <span className="font-medium text-ink">
                    {t('share.progressLabel', { progress: percent })}
                  </span>
                  <span className="font-mono text-xs tabular text-hermes-soft">{percent}%</span>
                </div>
                <Progress
                  value={percent}
                  className="mt-2"
                  aria-label={t('share.progressLabel', { progress: percent })}
                />
                <p className="mt-2 text-right font-mono text-[11px] tabular text-ink-muted">
                  {t('share.ofTotal', {
                    done: formatBytes(transferredBytes(transfer), language),
                    total: size,
                  })}
                </p>
              </div>
            )}
          </div>
        ) : transfer.state === 'completed' ? (
          <div className="flex flex-col items-center rounded-xl border border-ok/25 bg-ok/5 px-5 py-7 text-center">
            <span
              className="grid size-12 place-items-center rounded-full border border-ok/30 bg-ok/10 text-ok"
              aria-hidden="true"
            >
              <CheckCircle2 className="size-6" />
            </span>
            <p className="mt-3 font-display text-base font-semibold tracking-tight text-ink">
              {t('share.completed')}
            </p>
            <p className="mt-1 text-xs text-ink-muted">
              {transfer.file.name} · {size}
            </p>
          </div>
        ) : (
          <div className="flex flex-col items-center rounded-xl border border-line bg-void/40 px-5 py-7 text-center">
            <span
              className="grid size-12 place-items-center rounded-full border border-line bg-raised text-ink-muted"
              aria-hidden="true"
            >
              <XCircle className="size-6" />
            </span>
            <p className="mt-3 text-sm font-medium text-ink">
              {transfer.state === 'declined' ? t('share.declinedByPeer') : t('share.failed')}
            </p>
          </div>
        )}
      </div>

      {!inFlight && (
        <div className="mt-5 flex justify-center">
          <Button variant="secondary" onClick={onReset}>
            <RotateCcw />
            {t('share.sendAnother')}
          </Button>
        </div>
      )}
    </Card>
  );
}
