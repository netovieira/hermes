import type { ReactNode } from 'react';

/** Cabeçalho padrão de tela: kicker mono + título display + descrição + ações. */
export function PageHeader({
  kicker,
  title,
  description,
  actions,
}: {
  kicker: string;
  title: string;
  description: string;
  actions?: ReactNode;
}) {
  return (
    <header className="flex flex-col gap-4 sm:flex-row sm:items-end sm:justify-between">
      <div className="min-w-0 max-w-2xl">
        <p className="label-mono text-hermes-soft/80">{kicker}</p>
        <h1 className="mt-2 font-display text-[26px] font-semibold leading-tight tracking-tight text-ink text-balance sm:text-[28px]">
          {title}
        </h1>
        <p className="mt-2 text-sm leading-relaxed text-ink-muted">{description}</p>
      </div>
      {actions && <div className="flex shrink-0 flex-wrap items-center gap-2">{actions}</div>}
    </header>
  );
}
