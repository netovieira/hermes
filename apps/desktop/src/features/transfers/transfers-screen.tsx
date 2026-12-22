import { useTranslation } from 'react-i18next';
import { useHermes } from '@/application/hermes-context';
import { useNavigation } from '@/application/navigation';
import { isSessionActive } from '@/domain/session/session';
import { Button } from '@/components/ui/button';
import { EmptyState } from '@/components/composed/empty-state';
import { PageHeader } from '@/components/composed/page-header';
import { TransferItem } from '@/components/composed/transfer-item';
import { TransferIllustration } from '@/components/brand/hermes-brand';

/** Histórico de transferências da sessão (enviadas e recebidas). */
export function TransfersScreen() {
  const { t } = useTranslation();
  const { state } = useHermes();
  const { navigate } = useNavigation();
  const active = isSessionActive(state.session);

  return (
    <div className="space-y-6">
      <PageHeader
        kicker={t('nav.sectionSession')}
        title={t('transfers.title')}
        description={t('transfers.subtitle')}
      />

      {state.transfers.length === 0 ? (
        <EmptyState
          illustration={<TransferIllustration className="w-full text-ink-soft" quiet />}
          title={t('transfers.empty')}
          description={t('transfers.emptyHint')}
          action={
            <Button onClick={() => navigate(active ? 'share' : 'devices')}>
              {active ? t('nav.share') : t('devices.title')}
            </Button>
          }
        />
      ) : (
        <div className="max-w-3xl space-y-3">
          {state.transfers.map((transfer) => (
            <TransferItem key={transfer.id} transfer={transfer} />
          ))}
        </div>
      )}
    </div>
  );
}
