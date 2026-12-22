import { useMemo, useState } from 'react';
import {
  CheckCircle2,
  RefreshCw,
  Search,
  SearchX,
  X,
} from 'lucide-react';
import { useTranslation } from 'react-i18next';
import { useHermes } from '@/application/hermes-context';
import { useNavigation } from '@/application/navigation';
import {
  appMatchesQuery,
  matchesAppFilter,
  type AppCatalogFilter,
  type InstalledApp,
  type InstalledAppId,
} from '@/domain/apps/installed-app';
import type { LauncherShortcut } from '@/domain/apps/launcher-shortcut';
import { isSessionActive } from '@/domain/session/session';
import { Button } from '@/components/ui/button';
import { Card } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { EmptyState } from '@/components/composed/empty-state';
import { InstalledAppCard } from '@/components/composed/installed-app-card';
import { PageHeader } from '@/components/composed/page-header';
import { StatusDot } from '@/components/composed/status-dot';
import { PortalIllustration } from '@/components/brand/hermes-brand';
import { normalizeLanguage } from '@/lib/i18n';
import { cn } from '@/lib/utils';

const FILTERS: Array<{ value: AppCatalogFilter; labelKey: string; groupKey: string }> = [
  { value: 'all', labelKey: 'apps.filterAll', groupKey: 'apps.filterAll' },
  { value: 'applications', labelKey: 'apps.filterApplications', groupKey: 'apps.groupApplications' },
  { value: 'system', labelKey: 'apps.filterSystem', groupKey: 'apps.groupSystem' },
  { value: 'emulators', labelKey: 'apps.filterEmulators', groupKey: 'apps.groupEmulators' },
  { value: 'special', labelKey: 'apps.filterSpecial', groupKey: 'apps.groupSpecial' },
];

const ALL_SECTIONS: Array<{ filter: AppCatalogFilter; labelKey: string }> = [
  { filter: 'special', labelKey: 'apps.groupSpecial' },
  { filter: 'applications', labelKey: 'apps.groupApplications' },
  { filter: 'system', labelKey: 'apps.groupSystem' },
  { filter: 'emulators', labelKey: 'apps.groupEmulators' },
];

interface Notice {
  tone: 'created' | 'removed';
  appName: string;
  path: string;
}

/**
 * Catálogo de apps instalados no Mac (MockEngine hoje; motor nativo depois).
 * Abre o app no Mac e cria atalhos `.desktop` no menu de aplicativos do Ubuntu.
 */
export function AppsScreen() {
  const { t, i18n } = useTranslation();
  const { state, actions, engineMode } = useHermes();
  const { navigate } = useNavigation();
  const language = normalizeLanguage(i18n.language);

  const [query, setQuery] = useState('');
  const [filter, setFilter] = useState<AppCatalogFilter>('all');
  const [refreshing, setRefreshing] = useState(false);
  const [busyAppId, setBusyAppId] = useState<InstalledAppId | null>(null);
  const [notice, setNotice] = useState<Notice | null>(null);

  const active = isSessionActive(state.session);
  const connectedDevice = state.devices.find((device) => device.id === state.session?.deviceId);

  const shortcutsByApp = useMemo(
    () => new Map(state.shortcuts.map((shortcut) => [shortcut.appId, shortcut])),
    [state.shortcuts],
  );

  const sortedApps = useMemo(
    () =>
      [...state.apps].sort((a, b) =>
        a.name.localeCompare(b.name, language, { sensitivity: 'base' }),
      ),
    [state.apps, language],
  );

  const counts = useMemo<Record<AppCatalogFilter, number>>(
    () => ({
      all: state.apps.length,
      applications: state.apps.filter((app) => matchesAppFilter(app, 'applications')).length,
      system: state.apps.filter((app) => matchesAppFilter(app, 'system')).length,
      emulators: state.apps.filter((app) => matchesAppFilter(app, 'emulators')).length,
      special: state.apps.filter((app) => matchesAppFilter(app, 'special')).length,
    }),
    [state.apps],
  );

  const filteredApps = useMemo(
    () =>
      sortedApps.filter(
        (app) => matchesAppFilter(app, filter) && appMatchesQuery(app, query),
      ),
    [sortedApps, filter, query],
  );

  const sections = useMemo(() => {
    if (filter === 'all') {
      return ALL_SECTIONS.map((section) => ({
        key: section.filter,
        labelKey: section.labelKey,
        apps: filteredApps.filter((app) => matchesAppFilter(app, section.filter)),
      })).filter((section) => section.apps.length > 0);
    }
    const activeFilter = FILTERS.find((item) => item.value === filter);
    return [
      {
        key: filter,
        labelKey: activeFilter?.groupKey ?? 'apps.filterAll',
        apps: filteredApps,
      },
    ];
  }, [filter, filteredApps]);

  const runningCount = state.apps.filter((app) => app.running).length;

  const refresh = async () => {
    setRefreshing(true);
    await actions.refreshApps();
    setRefreshing(false);
  };

  const createShortcut = async (app: InstalledApp) => {
    setBusyAppId(app.id);
    const shortcut = await actions.createAppShortcut(app.id);
    setBusyAppId(null);
    if (shortcut) {
      setNotice({ tone: 'created', appName: app.name, path: shortcut.path });
    }
  };

  const removeShortcut = async (app: InstalledApp, shortcut: LauncherShortcut) => {
    setBusyAppId(app.id);
    await actions.removeAppShortcut(app.id);
    setBusyAppId(null);
    setNotice({ tone: 'removed', appName: app.name, path: shortcut.path });
  };

  return (
    <div className="space-y-6">
      <PageHeader
        kicker={t('nav.sectionSession')}
        title={t('apps.title')}
        description={t('apps.subtitle')}
        actions={
          active ? (
            <>
              {connectedDevice && (
                <span className="inline-flex items-center gap-2 rounded-full border border-line bg-raised px-3 py-1.5 text-xs text-ink-soft">
                  <StatusDot tone="ok" pulse className="size-1.5" />
                  {connectedDevice.name}
                </span>
              )}
              <Button
                variant="secondary"
                size="sm"
                onClick={() => void refresh()}
                disabled={refreshing}
              >
                <RefreshCw className={cn(refreshing && 'animate-spin')} />
                {t('apps.refresh')}
              </Button>
            </>
          ) : undefined
        }
      />

      {!active ? (
        <EmptyState
          illustration={<PortalIllustration className="w-full" />}
          title={t('apps.needConnection')}
          description={t('apps.needConnectionHint')}
          action={<Button onClick={() => navigate('devices')}>{t('apps.goToDevices')}</Button>}
        />
      ) : state.apps.length === 0 ? (
        <EmptyState
          illustration={<PortalIllustration className="w-full" />}
          title={t('apps.emptyCatalog')}
          description={t('apps.emptyCatalogHint')}
          action={
            <Button variant="secondary" onClick={() => void refresh()} disabled={refreshing}>
              <RefreshCw className={cn(refreshing && 'animate-spin')} />
              {t('apps.refresh')}
            </Button>
          }
        />
      ) : (
        <>
          {/* Barra de busca + filtros por origem/categoria */}
          <Card className="p-3">
            <div className="flex flex-col gap-3 xl:flex-row xl:items-center">
              <div className="relative min-w-0 flex-1">
                <Search
                  className="pointer-events-none absolute left-3 top-1/2 size-4 -translate-y-1/2 text-ink-faint"
                  aria-hidden="true"
                />
                <Input
                  value={query}
                  onChange={(event) => setQuery(event.target.value)}
                  placeholder={t('apps.searchPlaceholder')}
                  aria-label={t('apps.searchLabel')}
                  className="pl-9 pr-9"
                  autoComplete="off"
                  spellCheck={false}
                />
                {query && (
                  <button
                    type="button"
                    onClick={() => setQuery('')}
                    aria-label={t('apps.clearSearch')}
                    className="absolute right-2 top-1/2 grid size-6 -translate-y-1/2 cursor-pointer place-items-center rounded-md text-ink-faint transition-colors duration-150 hover:bg-raised hover:text-ink"
                  >
                    <X className="size-3.5" aria-hidden="true" />
                  </button>
                )}
              </div>

              <div
                role="group"
                aria-label={t('apps.filterLabel')}
                className="flex flex-wrap items-center gap-1.5"
              >
                {FILTERS.map((item) => {
                  const selected = filter === item.value;
                  return (
                    <button
                      key={item.value}
                      type="button"
                      aria-pressed={selected}
                      onClick={() => setFilter(item.value)}
                      className={cn(
                        'inline-flex h-8 cursor-pointer items-center gap-1.5 rounded-full border px-3 text-xs font-medium transition-colors duration-150',
                        selected
                          ? 'border-hermes/50 bg-hermes/10 text-hermes-soft'
                          : 'border-line bg-raised/40 text-ink-muted hover:border-line-strong hover:text-ink',
                      )}
                    >
                      {t(item.labelKey)}
                      <span
                        className={cn(
                          'font-mono text-[10px] tabular',
                          selected ? 'text-hermes-soft/80' : 'text-ink-faint',
                        )}
                      >
                        {counts[item.value]}
                      </span>
                    </button>
                  );
                })}
              </div>
            </div>
          </Card>

          <p className="label-mono flex flex-wrap items-center gap-x-2 gap-y-1">
            <span>{t('apps.appCount', { count: state.apps.length })}</span>
            <span aria-hidden="true">·</span>
            <span>{t('apps.runningCount', { count: runningCount })}</span>
            {state.shortcuts.length > 0 && (
              <>
                <span aria-hidden="true">·</span>
                <span className="text-hermes-soft/80">
                  {t('apps.shortcutCount', { count: state.shortcuts.length })}
                </span>
              </>
            )}
          </p>

          {/* Feedback da criação/remoção do atalho */}
          {notice && (
            <div
              role="status"
              aria-live="polite"
              className="flex items-start gap-3 rounded-xl border border-ok/25 bg-ok/10 px-4 py-3"
            >
              <CheckCircle2 className="mt-0.5 size-4 shrink-0 text-ok" aria-hidden="true" />
              <div className="min-w-0 flex-1">
                <p className="text-[13px] font-medium leading-relaxed text-ink">
                  {notice.tone === 'created'
                    ? t('apps.shortcutCreatedNotice', { name: notice.appName })
                    : t('apps.shortcutRemovedNotice', { name: notice.appName })}
                </p>
                {notice.path && (
                  <p
                    className="mt-0.5 truncate font-mono text-[11px] text-ink-muted"
                    title={notice.path}
                  >
                    {notice.path}
                  </p>
                )}
                {notice.tone === 'created' && engineMode === 'mock' && (
                  <p className="mt-1 text-[11px] leading-relaxed text-ink-faint">
                    {t('apps.shortcutDemoNote')}
                  </p>
                )}
              </div>
              <Button
                variant="ghost"
                size="icon-sm"
                aria-label={t('common.close')}
                onClick={() => setNotice(null)}
              >
                <X />
              </Button>
            </div>
          )}

          {filteredApps.length === 0 ? (
            <EmptyState
              compact
              illustration={<SearchX className="mx-auto size-9 text-ink-faint" aria-hidden="true" />}
              title={t('apps.empty')}
              description={t('apps.emptyHint')}
              action={
                <Button
                  variant="secondary"
                  size="sm"
                  onClick={() => {
                    setQuery('');
                    setFilter('all');
                  }}
                >
                  {t('apps.clearFilters')}
                </Button>
              }
            />
          ) : (
            <div className="space-y-8">
              {sections.map((section) => (
                <section
                  key={section.key}
                  aria-labelledby={`apps-group-${section.key}`}
                >
                  <div className="mb-3 flex items-baseline justify-between gap-3">
                    <h2
                      id={`apps-group-${section.key}`}
                      className="font-display text-base font-semibold tracking-tight text-ink"
                    >
                      {t(section.labelKey)}
                    </h2>
                    <span className="font-mono text-[11px] tabular text-ink-faint">
                      {section.apps.length}
                    </span>
                  </div>
                  <ul className="grid gap-3 [grid-template-columns:repeat(auto-fill,minmax(292px,1fr))]">
                    {section.apps.map((app) => {
                      const shortcut = shortcutsByApp.get(app.id);
                      return (
                        <li key={app.id}>
                          <InstalledAppCard
                            app={app}
                            shortcut={shortcut}
                            busy={busyAppId === app.id}
                            onOpen={() => void actions.openApp(app.id)}
                            onCreateShortcut={() => void createShortcut(app)}
                            onRemoveShortcut={() => {
                              if (shortcut) void removeShortcut(app, shortcut);
                            }}
                          />
                        </li>
                      );
                    })}
                  </ul>
                </section>
              ))}
            </div>
          )}
        </>
      )}
    </div>
  );
}
