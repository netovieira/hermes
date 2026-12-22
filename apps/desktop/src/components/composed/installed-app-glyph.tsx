import {
  AppWindow,
  BookOpen,
  Calculator,
  Calendar,
  Clock,
  CloudSun,
  Code2,
  Compass,
  Cpu,
  FileText,
  Film,
  Folder,
  Gamepad2,
  HardDrive,
  House,
  Image,
  KeyRound,
  ListChecks,
  Mail,
  Map,
  MessageSquare,
  Music,
  Network,
  NotebookPen,
  Presentation,
  Settings,
  ShoppingBag,
  Smartphone,
  SquareTerminal,
  Trash2,
  Wrench,
  type LucideIcon,
} from 'lucide-react';
import type { InstalledAppGlyph as InstalledAppGlyphKind } from '@/domain/apps/installed-app';
import { cn } from '@/lib/utils';

// Glifo neutro por família de app. Sem ícones reais de marca no repositório:
// a forma + o nome identificam o app, e o acento carmim fica para estado/ação.
const APP_ICONS: Record<InstalledAppGlyphKind, LucideIcon> = {
  generic: AppWindow,
  browser: Compass,
  settings: Settings,
  store: ShoppingBag,
  finder: Folder,
  trash: Trash2,
  phone: Smartphone,
  game: Gamepad2,
  emulator: Cpu,
  code: Code2,
  terminal: SquareTerminal,
  editor: FileText,
  slides: Presentation,
  mail: Mail,
  message: MessageSquare,
  calendar: Calendar,
  photo: Image,
  music: Music,
  video: Film,
  weather: CloudSun,
  map: Map,
  notes: NotebookPen,
  reminder: ListChecks,
  clock: Clock,
  home: House,
  security: KeyRound,
  network: Network,
  disk: HardDrive,
  book: BookOpen,
  calculator: Calculator,
  utility: Wrench,
};

/** Tile do app instalado no catálogo (mesma linguagem visual do AppGlyph das janelas). */
export function InstalledAppGlyph({
  glyph,
  className,
}: {
  glyph: InstalledAppGlyphKind;
  className?: string;
}) {
  const Icon = APP_ICONS[glyph];
  return (
    <span
      className={cn(
        'grid size-10 shrink-0 place-items-center rounded-xl border border-line bg-inset text-ink-soft',
        className,
      )}
      aria-hidden="true"
    >
      <Icon className="size-5" strokeWidth={1.75} />
    </span>
  );
}
