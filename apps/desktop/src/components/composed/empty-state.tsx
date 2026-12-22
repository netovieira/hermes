import type { ReactNode } from 'react';
import { cn } from '@/lib/utils';

/** Estado vazio padrão: ilustração, título, explicação curta e uma ação. */
export function EmptyState({
  illustration,
  title,
  description,
  action,
  compact = false,
  className,
}: {
  illustration?: ReactNode;
  title: string;
  description?: string;
  action?: ReactNode;
  compact?: boolean;
  className?: string;
}) {
  return (
    <div
      className={cn(
        'cosmos-bg flex flex-col items-center justify-center rounded-2xl border border-dashed border-line px-6 text-center',
        compact ? 'py-9' : 'py-14',
        className,
      )}
    >
      {illustration && <div className="mb-4 w-full max-w-[236px]">{illustration}</div>}
      <h2 className="font-display text-lg font-semibold tracking-tight text-ink text-balance">
        {title}
      </h2>
      {description && (
        <p className="mt-1.5 max-w-sm text-[13px] leading-relaxed text-ink-muted">{description}</p>
      )}
      {action && <div className="mt-5">{action}</div>}
    </div>
  );
}
