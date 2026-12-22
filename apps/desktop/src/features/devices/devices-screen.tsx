import { useState } from 'react';
import { Accessibility, MonitorUp, RefreshCw, ShieldCheck } from 'lucide-react';
import { useTranslation } from 'react-i18next';
import { useHermes } from '@/application/hermes-context';
import { useNavigation } from '@/application/navigation';
import type { PermissionKey } from '@/domain/discovery/device';
import { isSessionActive } from '@/domain/session/session';
import { Button } from '@/components/ui/button';
import {
  Card,
  CardContent,
  CardDescription,
  CardFooter,
  CardHeader,
  CardTitle,
} from '@/components/ui/card';
import { DeviceCard } from '@/components/composed/device-card';
import { EmptyState } from '@/components/composed/empty-state';
import { PageHeader } from '@/components/composed/page-header';
import { PermissionStep } from '@/components/composed/permission-step';
import { StatusDot } from '@/components/composed/status-dot';
import { ScanIllustration } from '@/components/brand/hermes-brand';
import { normalizeLanguage } from '@/lib/i18n';
import { cn, formatTime } from '@/lib/utils';

/** Tela de conexão: descobre o Mac, mostra permissões do macOS e abre a sessão. */
export function DevicesScreen() {
  const { t, i18n } = useTranslation();
  const { state, scanning, actions, engineMode } = useHermes();
  const { navigate } = useNavigation();
  const [granting, setGranting] = useState<PermissionKey | null>(null);

  const language = normalizeLanguage(i18n.language);
  const session = state.session;
  const connected = isSessionActive(session);
  const connecting = session?.status === 'connecting';
  const primaryDevice = state.devices.find((device) => device.availability === 'online') ?? state.devices[0];

  const grant = async (permission: PermissionKey) => {
    if (!primaryDevice) return;
    setGranting(permission);
    await actions.requestPermission(primaryDevice.id, permission);
    setGranting(null);
  };

  const howSteps = [
    { number: '01', title: t('devices.howStep1Title'), description: t('devices.howStep1Desc') },
    { number: '02', title: t('devices.howStep2Title'), description: t('devices.howStep2Desc') },
    { number: '03', title: t('devices.howStep3Title'), description: t('devices.howStep3Desc') },
  ];

  const sessionRows = connected
    ? [
        { label: t('devices.sessionDevice'), value: primaryDevice?.name ?? session.deviceId },
        {
          label: t('devices.sessionAddress'),
          value: primaryDevice ? `${primaryDevice.endpoint.host}:${primaryDevice.endpoint.port}` : '—',
          mono: true,
        },
        {
          label: t('devices.sessionStarted'),
          value: session.startedAt ? formatTime(new Date(session.startedAt), language) : '—',
          mono: true,
        },
        {
          label: t('devices.sessionProtocol'),
          value: `Hermes v${session.protocolVersion}`,
          mono: true,
        },
        {
          label: t('devices.sessionEngine'),
          value: engineMode === 'mock' ? t('brand.demoBadge') : 'Sunshine + Moonlight',
        },
      ]
    : [];

  return (
    <div className="space-y-6">
      <PageHeader
        kicker={t('nav.sectionConnect')}
        title={t('devices.title')}
        description={t('devices.subtitle')}
        actions={
          <Button
            variant="secondary"
            size="sm"
            onClick={() => void actions.rescan()}
            disabled={scanning}
          >
            <RefreshCw className={cn(scanning && 'animate-spin')} />
            {t('devices.rescan')}
          </Button>
        }
      />

      <div className="grid gap-6 lg:grid-cols-[minmax(0,1.15fr)_minmax(0,0.85fr)]">
        {/* Coluna principal: Mac encontrado + fluxo de uso */}
        <section className="space-y-4" aria-live="polite">
          {scanning && state.devices.length === 0 ? (
            <Card className="cosmos-bg flex flex-col items-center px-6 py-10 text-center">
              <ScanIllustration className="w-full max-w-[228px]" />
              <p className="mt-3 flex items-center gap-2 text-sm text-ink-soft">
                <StatusDot tone="hermes" pulse />
                {t('devices.searching')}
              </p>
            </Card>
          ) : state.devices.length === 0 ? (
            <EmptyState
              illustration={<ScanIllustration className="w-full" />}
              title={t('devices.noServer')}
              description={t('devices.noServerHint')}
              action={
                <Button onClick={() => void actions.rescan()}>
                  <RefreshCw />
                  {t('devices.rescan')}
                </Button>
              }
            />
          ) : (
            <>
              {state.devices.map((device) => (
                <DeviceCard
                  key={device.id}
                  device={device}
                  connected={connected && session.deviceId === device.id}
                  connecting={connecting && session.deviceId === device.id}
                  onConnect={() => void actions.connect(device.id)}
                  onDisconnect={() => void actions.disconnect()}
                />
              ))}
            </>
          )}

          <Card className="p-5">
            <p className="label-mono">{t('devices.howItWorks')}</p>
            <ol className="mt-4 grid gap-5 sm:grid-cols-3">
              {howSteps.map((step) => (
                <li key={step.number}>
                  <span className="font-mono text-[11px] font-medium text-hermes-soft">
                    {step.number}
                  </span>
                  <h3 className="mt-1.5 text-sm font-semibold text-ink">{step.title}</h3>
                  <p className="mt-1 text-xs leading-relaxed text-ink-muted">{step.description}</p>
                </li>
              ))}
            </ol>
          </Card>
        </section>

        {/* Coluna lateral: permissões do macOS e resumo da sessão */}
        <div className="space-y-4">
          {primaryDevice && (
            <Card>
              <CardHeader>
                <div className="flex items-center gap-3">
                  <span
                    className="grid size-9 shrink-0 place-items-center rounded-xl border border-line bg-inset text-ink-soft"
                    aria-hidden="true"
                  >
                    <ShieldCheck className="size-[18px]" strokeWidth={1.75} />
                  </span>
                  <div>
                    <CardTitle>{t('devices.permissionsTitle')}</CardTitle>
                    <CardDescription className="mt-1">{t('devices.permissionsSubtitle')}</CardDescription>
                  </div>
                </div>
              </CardHeader>
              <CardContent>
                <ul className="divide-y divide-line">
                  <PermissionStep
                    icon={MonitorUp}
                    label={t('devices.screenRecording')}
                    description={t('devices.screenRecordingDesc')}
                    grantedLabel={t('devices.granted')}
                    pendingLabel={t('devices.pending')}
                    requestLabel={t('devices.openSettings')}
                    granted={primaryDevice.permissions.screenRecording}
                    granting={granting === 'screenRecording'}
                    onRequest={() => void grant('screenRecording')}
                  />
                  <PermissionStep
                    icon={Accessibility}
                    label={t('devices.accessibility')}
                    description={t('devices.accessibilityDesc')}
                    grantedLabel={t('devices.granted')}
                    pendingLabel={t('devices.pending')}
                    requestLabel={t('devices.openSettings')}
                    granted={primaryDevice.permissions.accessibility}
                    granting={granting === 'accessibility'}
                    onRequest={() => void grant('accessibility')}
                  />
                </ul>
              </CardContent>
              <CardFooter className="pt-0">
                <p className="font-mono text-[11px] leading-relaxed text-ink-faint">
                  {t('devices.settingsPath')}
                </p>
              </CardFooter>
            </Card>
          )}

          {connected && (
            <Card className="p-5 animate-fade-up">
              <div className="flex items-center justify-between gap-2">
                <p className="label-mono">{t('devices.sessionTitle')}</p>
                <span className="inline-flex items-center gap-2 text-xs font-medium text-ok">
                  <StatusDot tone="ok" pulse />
                  {t('common.connected')}
                </span>
              </div>
              <dl className="mt-4 space-y-3">
                {sessionRows.map((row) => (
                  <div key={row.label} className="flex items-baseline justify-between gap-4 text-[13px]">
                    <dt className="shrink-0 text-ink-muted">{row.label}</dt>
                    <dd
                      className={cn(
                        'min-w-0 truncate text-right text-ink',
                        row.mono && 'font-mono text-xs tabular',
                      )}
                    >
                      {row.value}
                    </dd>
                  </div>
                ))}
              </dl>
              <Button
                variant="secondary"
                size="sm"
                className="mt-5 w-full"
                onClick={() => navigate('windows')}
              >
                {t('windows.title')}
              </Button>
            </Card>
          )}
        </div>
      </div>
    </div>
  );
}
