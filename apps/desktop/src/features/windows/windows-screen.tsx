import { useTranslation } from 'react-i18next';
import { useHermes } from '@/application/hermes-context';
import { useNavigation } from '@/application/navigation';
import { isSessionActive } from '@/domain/session/session';
import { Button } from '@/components/ui/button';
import { EmptyState } from '@/components/composed/empty-state';
import { PageHeader } from '@/components/composed/page-header';
import { StatusDot } from '@/components/composed/status-dot';
import { WindowCard } from '@/components/composed/window-card';
import { PortalIllustration } from '@/components/brand/hermes-brand';

/** Catálogo de janelas do Mac: abrir, focar, minimizar, restaurar e fechar. */
export function WindowsScreen() {
  const { t } = useTranslation();
  const { state, actions } = useHermes();
  const { navigate } = useNavigation();

  const active = isSessionActive(state.session);
  const connectedDevice = state.devices.find((device) => device.id === state.session?.deviceId);
  const appCount = new Set(state.windows.map((window) => window.appName)).size;

  return (
    <div className="space-y-6">
      <PageHeader
        kicker={t('nav.sectionSession')}
        title={t('windows.title')}
        description={t('windows.subtitle')}
        actions={
          active && connectedDevice ? (
            <span className="inline-flex items-center gap-2 rounded-full border border-line bg-raised px-3 py-1.5 text-xs text-ink-soft">
              <StatusDot tone="ok" pulse className="size-1.5" />
              {connectedDevice.name}
            </span>
          ) : undefined
        }
      />

      {!active ? (
        <EmptyState
          illustration={<PortalIllustration className="w-full" />}
          title={t('devices.selectHint')}
          description={t('windows.emptyHint')}
          action={<Button onClick={() => navigate('devices')}>{t('devices.title')}</Button>}
        />
      ) : state.windows.length === 0 ? (
        <EmptyState
          illustration={<PortalIllustration className="w-full" />}
          title={t('windows.empty')}
          description={t('windows.emptyHint')}
          action={
            <Button variant="secondary" onClick={() => navigate('devices')}>
              {t('windows.orConnect')}
            </Button>
          }
        />
      ) : (
        <>
          <p className="label-mono">
            {t('windows.appCount', { count: appCount })} ·{' '}
            {t('windows.openCount', { count: state.streams.length })}
          </p>
          <div className="grid gap-4 [grid-template-columns:repeat(auto-fill,minmax(272px,1fr))]">
            {state.windows.map((window) => (
              <WindowCard
                key={window.id}
                window={window}
                streaming={state.streams.some((stream) => stream.windowId === window.id)}
                onOpen={() => void actions.openWindow(window.id)}
                onControl={(action) => void actions.controlWindow(window.id, action)}
                onViewStream={() => navigate('streams')}
              />
            ))}
          </div>
        </>
      )}
    </div>
  );
}
