import { cn } from '@/lib/utils';

export type StatusTone = 'ok' | 'warn' | 'bad' | 'hermes' | 'muted';

const TONE_BG: Record<StatusTone, string> = {
  ok: 'bg-ok',
  warn: 'bg-warn',
  bad: 'bg-bad',
  hermes: 'bg-hermes',
  muted: 'bg-ink-faint',
};

/** Ponto de estado — sempre acompanhado de rótulo textual (nunca só cor). */
export function StatusDot({
  tone,
  pulse = false,
  className,
}: {
  tone: StatusTone;
  pulse?: boolean;
  className?: string;
}) {
  return (
    <span className={cn('relative inline-flex size-2 shrink-0', className)} aria-hidden="true">
      {pulse && (
        <span className={cn('absolute inset-0 rounded-full animate-signal', TONE_BG[tone])} />
      )}
      <span className={cn('relative inline-flex size-2 rounded-full', TONE_BG[tone])} />
    </span>
  );
}
