import { useRef, useState, type ChangeEvent } from 'react';
import { BellRing, Check, FolderOpen, Inbox, Laptop, Send, ShieldCheck } from 'lucide-react';
import { useTranslation } from 'react-i18next';
import { useHermes } from '@/application/hermes-context';
import { useNavigation } from '@/application/navigation';
import { canAcceptSessions, type DeviceId } from '@/domain/discovery/device';
import { isSessionActive } from '@/domain/session/session';
import type { TransferFile, TransferId } from '@/domain/transfer/file-transfer';
import { DEMO_INCOMING_SIZE_BYTES, DEMO_SHARE_FILES } from '@/infrastructure/demo-files';
import { Button } from '@/components/ui/button';
import {
  Card,
  CardContent,
  CardDescription,
  CardHeader,
  CardTitle,
} from '@/components/ui/card';
import { EmptyState } from '@/components/composed/empty-state';
import { FileIcon } from '@/components/composed/file-icon';
import { PageHeader } from '@/components/composed/page-header';
import { TransferIllustration } from '@/components/brand/hermes-brand';
import { normalizeLanguage } from '@/lib/i18n';
import { cn, formatBytes } from '@/lib/utils';
import { IncomingTransferRow } from '@/features/share/incoming-transfer-row';
import { OutgoingPanel } from '@/features/share/outgoing-panel';

/** Passo numerado do fluxo de envio. */
function StepHeading({ number, title }: { number: string; title: string }) {
  return (
    <div className="flex items-center gap-2.5">
      <span className="grid size-6 shrink-0 place-items-center rounded-md border border-hermes/25 bg-hermes/10 font-mono text-[10px] font-semibold text-hermes-soft">
        {number}
      </span>
      <h2 className="font-display text-sm font-semibold tracking-tight text-ink">{title}</h2>
    </div>
  );
}

/** Marca de seleção de opção (linhas de arquivo e de dispositivo). */
function SelectionMark({ selected }: { selected: boolean }) {
  return (
    <span
      className={cn(
        'grid size-5 shrink-0 place-items-center rounded-full border transition-colors duration-150',
        selected
          ? 'border-hermes bg-hermes text-[#22060c]'
          : 'border-line-strong text-transparent',
      )}
      aria-hidden="true"
    >
      <Check className="size-3" strokeWidth={3} />
    </span>
  );
}

const optionRowClass = (selected: boolean) =>
  cn(
    'flex w-full cursor-pointer items-center gap-3 rounded-xl border p-3 text-left transition-colors duration-150',
    selected
      ? 'border-hermes/50 bg-hermes/5'
      : 'border-line bg-raised/40 hover:border-line-strong',
  );

/**
 * Compartilhar com Hermes: oferta de arquivo com aceite obrigatório no destino
 * e lista de pedidos recebidos para aceitar/recusar.
 */
export function ShareScreen() {
  const { t, i18n } = useTranslation();
  const { state, actions, engineMode } = useHermes();
  const { navigate } = useNavigation();
  const language = normalizeLanguage(i18n.language);
  const fileInputRef = useRef<HTMLInputElement>(null);

  const [selectedFile, setSelectedFile] = useState<TransferFile | null>(null);
  const [selectedDeviceId, setSelectedDeviceId] = useState<DeviceId | null>(null);
  const [activeOutgoingId, setActiveOutgoingId] = useState<TransferId | null>(null);

  const active = isSessionActive(state.session);
  const onlineDevices = state.devices.filter(
    (device) => device.availability === 'online' && canAcceptSessions(device),
  );
  const destinationId =
    selectedDeviceId && onlineDevices.some((device) => device.id === selectedDeviceId)
      ? selectedDeviceId
      : (state.session?.deviceId ?? null);

  const outgoing = activeOutgoingId
    ? (state.transfers.find((transfer) => transfer.id === activeOutgoingId) ?? null)
    : null;
  const incoming = state.transfers
    .filter((transfer) => transfer.direction === 'incoming')
    .slice(0, 4);
  const isCustomFile =
    selectedFile !== null &&
    !DEMO_SHARE_FILES.some(
      (file) => file.name === selectedFile.name && file.sizeBytes === selectedFile.sizeBytes,
    );

  const handleFilePick = (event: ChangeEvent<HTMLInputElement>) => {
    const file = event.target.files?.[0];
    if (file) {
      setSelectedFile({ name: file.name, sizeBytes: file.size });
    }
    // Permite escolher o mesmo arquivo de novo depois.
    event.target.value = '';
  };

  const handleSend = async () => {
    if (!selectedFile || !destinationId) return;
    const id = await actions.offerTransfer(destinationId, selectedFile);
    if (id) setActiveOutgoingId(id);
  };

  const handleSimulateIncoming = () => {
    actions.simulateIncoming(
      { name: t('share.demoIncomingFile'), sizeBytes: DEMO_INCOMING_SIZE_BYTES },
      t('share.demoIncomingPeer'),
    );
  };

  if (!active) {
    return (
      <div className="space-y-6">
        <PageHeader
          kicker={t('nav.sectionSession')}
          title={t('share.title')}
          description={t('share.subtitle')}
        />
        <EmptyState
          illustration={<TransferIllustration className="w-full" quiet />}
          title={t('share.needConnection')}
          description={t('share.needConnectionHint')}
          action={<Button onClick={() => navigate('devices')}>{t('share.goToDevices')}</Button>}
        />
      </div>
    );
  }

  return (
    <div className="space-y-6">
      <PageHeader
        kicker={t('nav.sectionSession')}
        title={t('share.title')}
        description={t('share.subtitle')}
      />

      <div className="grid items-start gap-6 lg:grid-cols-[minmax(0,1.05fr)_minmax(0,0.95fr)]">
        {/* Envio */}
        <div>
          {outgoing ? (
            <OutgoingPanel transfer={outgoing} onReset={() => setActiveOutgoingId(null)} />
          ) : (
            <Card className="space-y-6 p-5 sm:p-6">
              {/* 01 — arquivo */}
              <section>
                <StepHeading number="01" title={t('share.stepFile')} />
                <div className="mt-3 space-y-2" role="radiogroup" aria-label={t('share.stepFile')}>
                  {isCustomFile && selectedFile && (
                    <button
                      type="button"
                      role="radio"
                      aria-checked
                      className={optionRowClass(true)}
                      onClick={() => fileInputRef.current?.click()}
                    >
                      <FileIcon name={selectedFile.name} />
                      <span className="min-w-0 flex-1">
                        <span className="block truncate text-[13px] font-medium text-ink">
                          {selectedFile.name}
                        </span>
                        <span className="mt-0.5 block font-mono text-[11px] tabular text-ink-muted">
                          {formatBytes(selectedFile.sizeBytes, language)}
                        </span>
                      </span>
                      <SelectionMark selected />
                    </button>
                  )}
                  {DEMO_SHARE_FILES.map((file) => {
                    const selected =
                      selectedFile?.name === file.name &&
                      selectedFile.sizeBytes === file.sizeBytes;
                    return (
                      <button
                        key={file.name}
                        type="button"
                        role="radio"
                        aria-checked={selected}
                        className={optionRowClass(selected)}
                        onClick={() => setSelectedFile(file)}
                      >
                        <FileIcon name={file.name} />
                        <span className="min-w-0 flex-1">
                          <span className="block truncate text-[13px] font-medium text-ink">
                            {file.name}
                          </span>
                          <span className="mt-0.5 block font-mono text-[11px] tabular text-ink-muted">
                            {formatBytes(file.sizeBytes, language)}
                          </span>
                        </span>
                        <SelectionMark selected={selected} />
                      </button>
                    );
                  })}
                </div>
                <div className="mt-2 flex flex-wrap items-center justify-between gap-2">
                  <span className="text-[11px] text-ink-faint">{t('share.demoFilesNote')}</span>
                  <Button
                    variant="ghost"
                    size="sm"
                    onClick={() => fileInputRef.current?.click()}
                  >
                    <FolderOpen />
                    {t('share.pickFile')}
                  </Button>
                </div>
                <input
                  ref={fileInputRef}
                  type="file"
                  className="sr-only"
                  tabIndex={-1}
                  aria-hidden="true"
                  onChange={handleFilePick}
                />
              </section>

              {/* 02 — destino */}
              <section>
                <StepHeading number="02" title={t('share.stepDevice')} />
                <div
                  className="mt-3 space-y-2"
                  role="radiogroup"
                  aria-label={t('share.chooseDevice')}
                >
                  {onlineDevices.map((device) => {
                    const selected = destinationId === device.id;
                    return (
                      <button
                        key={device.id}
                        type="button"
                        role="radio"
                        aria-checked={selected}
                        className={optionRowClass(selected)}
                        onClick={() => setSelectedDeviceId(device.id)}
                      >
                        <span
                          className="grid size-10 shrink-0 place-items-center rounded-xl border border-line bg-inset text-ink-soft"
                          aria-hidden="true"
                        >
                          <Laptop className="size-5" strokeWidth={1.75} />
                        </span>
                        <span className="min-w-0 flex-1">
                          <span className="block truncate text-[13px] font-medium text-ink">
                            {device.name}
                          </span>
                          <span className="mt-0.5 block font-mono text-[11px] tabular text-ink-muted">
                            {device.endpoint.host}:{device.endpoint.port}
                          </span>
                        </span>
                        <SelectionMark selected={selected} />
                      </button>
                    );
                  })}
                </div>
              </section>

              {/* 03 — oferta */}
              <section>
                <StepHeading number="03" title={t('share.stepOffer')} />
                <div className="mt-3 flex flex-col gap-3">
                  <Button
                    className="w-full sm:w-auto sm:self-start"
                    onClick={() => void handleSend()}
                    disabled={!selectedFile || !destinationId || onlineDevices.length === 0}
                  >
                    <Send />
                    {t('share.send')}
                  </Button>
                  <p className="flex items-start gap-2 text-xs leading-relaxed text-ink-muted">
                    <ShieldCheck className="mt-0.5 size-3.5 shrink-0 text-ok" aria-hidden="true" />
                    {t('share.acceptRequired')}
                  </p>
                </div>
              </section>
            </Card>
          )}
        </div>

        {/* Pedidos recebidos */}
        <Card>
          <CardHeader>
            <div className="flex flex-wrap items-start justify-between gap-3">
              <div className="flex items-center gap-3">
                <span
                  className="grid size-9 shrink-0 place-items-center rounded-xl border border-line bg-inset text-ink-soft"
                  aria-hidden="true"
                >
                  <Inbox className="size-[18px]" strokeWidth={1.75} />
                </span>
                <div>
                  <CardTitle>{t('share.incomingTitle')}</CardTitle>
                  <CardDescription className="mt-1">{t('share.acceptRequired')}</CardDescription>
                </div>
              </div>
              {engineMode === 'mock' && (
                <Button variant="outline" size="sm" onClick={handleSimulateIncoming}>
                  <BellRing />
                  {t('share.simulateIncoming')}
                </Button>
              )}
            </div>
          </CardHeader>
          <CardContent>
            {incoming.length === 0 ? (
              <div className="flex flex-col items-center rounded-xl border border-dashed border-line px-4 py-9 text-center">
                <Inbox className="size-6 text-ink-faint" aria-hidden="true" />
                <p className="mt-2 text-sm font-medium text-ink-soft">{t('share.incomingEmpty')}</p>
                <p className="mt-1 max-w-xs text-xs leading-relaxed text-ink-muted">
                  {t('share.incomingEmptyHint')}
                </p>
              </div>
            ) : (
              <ul className="space-y-3">
                {incoming.map((transfer) => (
                  <IncomingTransferRow
                    key={transfer.id}
                    transfer={transfer}
                    onRespond={(accept) => void actions.respondToIncoming(transfer.id, accept)}
                  />
                ))}
              </ul>
            )}
          </CardContent>
        </Card>
      </div>
    </div>
  );
}
