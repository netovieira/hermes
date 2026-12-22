import { TriangleAlert, X } from 'lucide-react';
import { useTranslation } from 'react-i18next';
import { Button } from '@/components/ui/button';

/** Aviso de erro de ação (ex.: falha ao conectar) com opção de dispensar. */
export function ErrorBanner({ message, onDismiss }: { message: string; onDismiss: () => void }) {
  const { t } = useTranslation();
  return (
    <div
      role="alert"
      className="mb-6 flex items-start gap-3 rounded-xl border border-bad/30 bg-bad/10 px-4 py-3 text-[13px] leading-relaxed text-[#fecdd3]"
    >
      <TriangleAlert className="mt-0.5 size-4 shrink-0" aria-hidden="true" />
      <p className="flex-1">{message}</p>
      <Button
        variant="ghost"
        size="icon-sm"
        aria-label={t('common.close')}
        className="-my-0.5 -mr-1 shrink-0 text-[#fecdd3] hover:bg-bad/15 hover:text-ink"
        onClick={onDismiss}
      >
        <X />
      </Button>
    </div>
  );
}
