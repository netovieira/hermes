import { AppWindow } from 'lucide-react';
import { useTranslation } from 'react-i18next';
import { useHermes } from '@/application/hermes-context';
import { useNavigation } from '@/application/navigation';
import { isSessionActive } from '@/domain/session/session';
import { Button } from '@/components/ui/button';
import { EmptyState } from '@/components/composed/empty-state';
import { PageHeader } from '@/components/composed/page-header';
import { StreamCard } from '@/components/composed/stream-card';
import { PortalIllustration } from '@/components/brand/hermes-brand';

/** Janelas transmitidas agora + telemetria + controles de janela. */
export function StreamsScreen() {
  const { t } = useTranslation();
  const { state, actions } = useHermes();
  const { navigate } = useNavigation();

  const active = isSessionActive(state.session);
  const items = state.streams.flatMap((stream) => {
    const window = state.windows.find((item) => item.id === stream.windowId);
    return window ? [{ stream, window }] : [];
  });

  return (
    <div className="space-y-6">
      <PageHeader
        kicker={t('nav.sectionSession')}
        title={t('streams.title')}
        description={t('streams.subtitle')}
        actions={
          items.length > 0 ? (
            <Button variant="secondary" size="sm" onClick={() => navigate('windows')}>
              <AppWindow />
              {t('streams.browse')}
            </Button>
          ) : undefined
        }
      />

      {items.length === 0 ? (
        !active ? (
          <EmptyState
            illustration={<PortalIllustration className="w-full" />}
            title={t('devices.selectHint')}
            description={t('streams.emptyHint')}
            action={<Button onClick={() => navigate('devices')}>{t('devices.title')}</Button>}
          />
        ) : (
          <EmptyState
            illustration={<PortalIllustration className="w-full" />}
            title={t('streams.empty')}
            description={t('streams.emptyHint')}
            action={
              <Button onClick={() => navigate('windows')}>
                <AppWindow />
                {t('streams.browse')}
              </Button>
            }
          />
        )
      ) : (
        <div className={`grid gap-5 ${items.length > 1 ? 'xl:grid-cols-2' : 'max-w-3xl'}`}>
          {items.map(({ window }) => (
            <StreamCard
              key={window.id}
              window={window}
              telemetry={state.telemetry[window.id]}
              onControl={(action) => void actions.controlWindow(window.id, action)}
            />
          ))}
        </div>
      )}
    </div>
  );
}
