import {
  AppWindow,
  Compass,
  FileText,
  Folder,
  Presentation,
  SquareTerminal,
  type LucideIcon,
} from 'lucide-react';
import type { AppKind } from '@/domain/window/remote-window';
import { cn } from '@/lib/utils';

// Glifo por tipo de app. Neutro de propósito: a cor de marca fica reservada para
// ação e estado; o app é identificado pela forma + nome.
const APP_ICONS: Record<AppKind, LucideIcon> = {
  browser: Compass,
  terminal: SquareTerminal,
  editor: FileText,
  slides: Presentation,
  finder: Folder,
  generic: AppWindow,
};

/** Ícone do app (sem o tile) — usado em barras de título e listas densas. */
export function appIconFor(kind: AppKind): LucideIcon {
  return APP_ICONS[kind];
}

export function AppGlyph({
  kind,
  className,
  tileClassName,
}: {
  kind: AppKind;
  className?: string;
  tileClassName?: string;
}) {
  const Icon = APP_ICONS[kind];
  return (
    <span
      className={cn(
        'grid size-10 shrink-0 place-items-center rounded-xl border border-line bg-inset text-ink-soft',
        tileClassName,
      )}
      aria-hidden="true"
    >
      <Icon className={cn('size-5', className)} strokeWidth={1.75} />
    </span>
  );
}
