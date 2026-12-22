import { useState, type ReactNode } from 'react';
import {
  AppWindow,
  ArrowLeftRight,
  Boxes,
  FlaskConical,
  Menu,
  MonitorPlay,
  MonitorSmartphone,
  Send,
  Settings,
  type LucideIcon,
} from 'lucide-react';
import { useTranslation } from 'react-i18next';
import { useHermes } from '@/application/hermes-context';
import { useNavigation, type Route } from '@/application/navigation';
import { isSessionActive } from '@/domain/session/session';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Sheet, SheetContent, SheetDescription, SheetTitle } from '@/components/ui/sheet';
import { ErrorBanner } from '@/components/composed/error-banner';
import { LanguageSwitcher } from '@/components/composed/language-switcher';
import { StatusDot } from '@/components/composed/status-dot';
import { HermesMark, HermesWordmark } from '@/components/brand/hermes-brand';
import { cn } from '@/lib/utils';

interface NavItem {
  route: Route;
  labelKey: string;
  icon: LucideIcon;
}

const NAV_SECTIONS: Array<{ labelKey: string; items: NavItem[] }> = [
  {
    labelKey: 'nav.sectionConnect',
    items: [{ route: 'devices', labelKey: 'nav.devices', icon: MonitorSmartphone }],
  },
  {
    labelKey: 'nav.sectionSession',
    items: [
      { route: 'apps', labelKey: 'nav.apps', icon: Boxes },
      { route: 'windows', labelKey: 'nav.windows', icon: AppWindow },
      { route: 'streams', labelKey: 'nav.streams', icon: MonitorPlay },
      { route: 'share', labelKey: 'nav.share', icon: Send },
      { route: 'transfers', labelKey: 'nav.transfers', icon: ArrowLeftRight },
    ],
  },
];

const SETTINGS_ITEM: NavItem = { route: 'settings', labelKey: 'nav.settings', icon: Settings };

function NavButton({
  item,
  active,
  badge,
  onClick,
}: {
  item: NavItem;
  active: boolean;
  badge?: number;
  onClick: () => void;
}) {
  const { t } = useTranslation();
  const Icon = item.icon;
  return (
    <button
      type="button"
      onClick={onClick}
      aria-current={active ? 'page' : undefined}
      className={cn(
        'group flex w-full cursor-pointer items-center gap-2.5 rounded-lg border px-2.5 py-2 text-left text-[13px] font-medium transition-colors duration-150',
        active
          ? 'border-line bg-raised text-ink'
          : 'border-transparent text-ink-muted hover:bg-raised/60 hover:text-ink',
      )}
    >
      <Icon
        className={cn(
          'size-4 shrink-0 transition-colors duration-150',
          active ? 'text-hermes-soft' : 'text-ink-faint group-hover:text-ink-muted',
        )}
        strokeWidth={1.75}
        aria-hidden="true"
      />
      <span className="flex-1 truncate">{t(item.labelKey)}</span>
      {badge !== undefined && badge > 0 && (
        <span className="rounded-full bg-hermes/15 px-1.5 py-0.5 font-mono text-[10px] tabular leading-none text-hermes-soft">
          {badge}
        </span>
      )}
    </button>
  );
}

/** Conteúdo da barra lateral — o mesmo no desktop e no sheet do mobile. */
function SidebarContent({ onNavigate }: { onNavigate?: () => void }) {
  const { t } = useTranslation();
  const { route, navigate } = useNavigation();
  const { state } = useHermes();

  const active = isSessionActive(state.session);
  const connectedDevice = state.devices.find((device) => device.id === state.session?.deviceId);
  const streamCount = state.streams.length;

  const go = (next: Route) => {
    navigate(next);
    onNavigate?.();
  };

  return (
    <div className="flex h-full flex-col gap-6 p-4">
      <HermesWordmark className="px-1 pt-1" />

      <nav className="flex flex-1 flex-col gap-5 overflow-y-auto" aria-label={t('brand.name')}>
        {NAV_SECTIONS.map((section) => (
          <div key={section.labelKey}>
            <p className="label-mono px-2.5 pb-2 text-[10px]">{t(section.labelKey)}</p>
            <ul className="space-y-0.5">
              {section.items.map((item) => (
                <li key={item.route}>
                  <NavButton
                    item={item}
                    active={route === item.route}
                    badge={item.route === 'streams' ? streamCount : undefined}
                    onClick={() => go(item.route)}
                  />
                </li>
              ))}
            </ul>
          </div>
        ))}

        <div className="mt-auto space-y-2">
          <NavButton
            item={SETTINGS_ITEM}
            active={route === 'settings'}
            onClick={() => go('settings')}
          />

          {/* Resumo da conexão — clicar leva para Dispositivos */}
          <button
            type="button"
            onClick={() => go('devices')}
            className={cn(
              'block w-full cursor-pointer rounded-xl border p-3 text-left transition-colors duration-150',
              active
                ? 'border-hermes/30 bg-hermes-night/70 hover:border-hermes/50'
                : 'border-line bg-raised/50 hover:border-line-strong',
            )}
          >
            <span className="flex items-center gap-2 text-xs font-medium text-ink-soft">
              <StatusDot tone={active ? 'ok' : 'muted'} pulse={active} />
              {active ? t('common.connected') : t('common.offline')}
            </span>
            <span className="mt-1.5 block truncate text-[13px] font-semibold text-ink">
              {active ? (connectedDevice?.name ?? state.session?.deviceId) : t('devices.selectHint')}
            </span>
          </button>

          <div className="flex items-center justify-between gap-2 px-1 pt-1">
            <Badge variant="outline" className="border-dashed">
              <FlaskConical />
              {t('brand.demoBadge')}
            </Badge>
            <span className="font-mono text-[10px] text-ink-faint">v0.1.0</span>
          </div>

          <LanguageSwitcher />
        </div>
      </nav>
    </div>
  );
}

/** Casca da aplicação: sidebar (desktop) / sheet (mobile), topbar e área de conteúdo. */
export function AppShell({ children }: { children: ReactNode }) {
  const { t } = useTranslation();
  const { route } = useNavigation();
  const { actionError, clearActionError } = useHermes();
  const [menuOpen, setMenuOpen] = useState(false);

  return (
    <div className="min-h-screen bg-void text-ink">
      {/* Halo carmim bem discreto no topo — a "luz do portal". */}
      <div
        aria-hidden="true"
        className="pointer-events-none fixed inset-x-0 top-0 h-[420px] bg-[radial-gradient(ellipse_55%_100%_at_50%_0%,rgba(244,63,94,0.07),transparent_70%)]"
      />

      <div className="relative mx-auto flex min-h-screen max-w-[1600px]">
        <aside className="sticky top-0 hidden h-screen w-[248px] shrink-0 border-r border-line bg-surface md:flex md:flex-col">
          <SidebarContent />
        </aside>

        <div className="flex min-w-0 flex-1 flex-col">
          {/* Barra superior do mobile */}
          <header className="sticky top-0 z-30 flex h-14 items-center gap-3 border-b border-line bg-void/95 px-4 md:hidden">
            <Button
              variant="ghost"
              size="icon"
              aria-label={t('nav.menu')}
              onClick={() => setMenuOpen(true)}
            >
              <Menu />
            </Button>
            <HermesMark size="sm" />
            <span className="font-display text-[15px] font-bold tracking-tight text-ink">
              Hermes
            </span>
          </header>

          <main className="mx-auto w-full max-w-[1120px] flex-1 px-4 py-6 sm:px-6 sm:py-8 lg:px-10 lg:py-10">
            {actionError && <ErrorBanner message={actionError} onDismiss={clearActionError} />}
            <div key={route} className="animate-fade-up">
              {children}
            </div>
          </main>
        </div>
      </div>

      <Sheet open={menuOpen} onOpenChange={setMenuOpen}>
        <SheetContent>
          <SheetTitle className="sr-only">{t('brand.name')}</SheetTitle>
          <SheetDescription className="sr-only">{t('brand.tagline')}</SheetDescription>
          <SidebarContent onNavigate={() => setMenuOpen(false)} />
        </SheetContent>
      </Sheet>
    </div>
  );
}
