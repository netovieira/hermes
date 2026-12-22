import { Check, ExternalLink, Loader2, type LucideIcon } from 'lucide-react';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';

/**
 * Passo de permissão do macOS: estado concedido/pendente e o caminho para o
 * usuário liberar em Ajustes do Sistema. No mock, o botão simula esse clique.
 */
export function PermissionStep({
  icon: Icon,
  label,
  description,
  grantedLabel,
  pendingLabel,
  requestLabel,
  granted,
  granting,
  onRequest,
}: {
  icon: LucideIcon;
  label: string;
  description: string;
  grantedLabel: string;
  pendingLabel: string;
  requestLabel: string;
  granted: boolean;
  granting: boolean;
  onRequest: () => void;
}) {
  return (
    <li className="flex flex-wrap items-start gap-3 py-4 first:pt-0 last:pb-0">
      <span
        className={
          granted
            ? 'grid size-9 shrink-0 place-items-center rounded-xl border border-ok/25 bg-ok/10 text-ok'
            : 'grid size-9 shrink-0 place-items-center rounded-xl border border-warn/25 bg-warn/10 text-warn'
        }
        aria-hidden="true"
      >
        <Icon className="size-[18px]" strokeWidth={1.75} />
      </span>
      <div className="min-w-0 flex-1">
        <div className="flex flex-wrap items-center gap-x-2 gap-y-1">
          <span className="text-sm font-semibold text-ink">{label}</span>
          {granted ? (
            <Badge variant="ok">
              <Check />
              {grantedLabel}
            </Badge>
          ) : (
            <Badge variant="warn">{pendingLabel}</Badge>
          )}
        </div>
        <p className="mt-1 text-xs leading-relaxed text-ink-muted">{description}</p>
        {!granted && (
          <Button
            variant="secondary"
            size="sm"
            className="mt-3"
            onClick={onRequest}
            disabled={granting}
          >
            {granting ? <Loader2 className="animate-spin" /> : <ExternalLink />}
            {requestLabel}
          </Button>
        )}
      </div>
    </li>
  );
}
