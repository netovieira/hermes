import { Check, LoaderCircle, MonitorUp, SquarePlus, Trash2 } from 'lucide-react';
import { useTranslation } from 'react-i18next';
import type { InstalledApp } from '@/domain/apps/installed-app';
import type { LauncherShortcut } from '@/domain/apps/launcher-shortcut';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card } from '@/components/ui/card';
import { InstalledAppGlyph } from '@/components/composed/installed-app-glyph';
import { StatusDot } from '@/components/composed/status-dot';

/**
 * Card de um app instalado no Mac: nome, categoria, id/caminho, estado de
 * execução e ações (abrir no Mac, criar/remover atalho no menu do Ubuntu).
 */
export function InstalledAppCard({
  app,
  shortcut,
  busy,
  onOpen,
  onCreateShortcut,
  onRemoveShortcut,
}: {
  app: InstalledApp;
  shortcut?: LauncherShortcut;
  busy: boolean;
  onOpen: () => void;
  onCreateShortcut: () => void;
  onRemoveShortcut: () => void;
}) {
  const { t } = useTranslation();
  const category = t(`apps.categories.${app.category}`);
  const meta = app.version ? `${category} · v${app.version}` : category;
  const identifier = app.bundleId ?? app.path;

  return (
    <Card className="flex h-full flex-col p-4 transition-colors duration-150 hover:border-line-strong">
      <div className="flex items-start gap-3">
        <InstalledAppGlyph glyph={app.glyph} />
        <div className="min-w-0 flex-1">
          <div className="flex flex-wrap items-center gap-x-2 gap-y-1">
            <h3
              className="min-w-0 truncate text-sm font-semibold leading-snug text-ink"
              title={app.name}
            >
              {app.name}
            </h3>
            {app.running && (
              <Badge variant="ok">
                <StatusDot tone="ok" className="size-1.5" />
                {t('apps.running')}
              </Badge>
            )}
            {shortcut && (
              <Badge variant="hermes" title={shortcut.path}>
                <Check aria-hidden="true" />
                {t('apps.shortcutBadge')}
              </Badge>
            )}
          </div>
          <p className="mt-1 truncate text-xs text-ink-muted" title={meta}>
            {meta}
          </p>
          <p
            className="mt-1 truncate font-mono text-[10.5px] leading-relaxed text-ink-faint"
            title={identifier}
          >
            {identifier}
          </p>
        </div>
      </div>

      <div className="mt-3.5 flex flex-wrap items-center gap-2 border-t border-line pt-3">
        <Button
          variant="secondary"
          size="sm"
          onClick={onOpen}
          disabled={busy}
          aria-label={t('apps.openAria', { name: app.name })}
        >
          <MonitorUp />
          {t('apps.openOnMac')}
        </Button>

        {shortcut ? (
          <Button
            variant="outline"
            size="sm"
            className="border-hermes/30 text-hermes-soft hover:border-hermes/50 hover:bg-hermes/10 hover:text-hermes-soft"
            onClick={onRemoveShortcut}
            disabled={busy}
            title={shortcut.path}
            aria-label={t('apps.removeShortcutAria', { name: app.name })}
          >
            {busy ? <LoaderCircle className="animate-spin" /> : <Trash2 />}
            {t('apps.removeShortcut')}
          </Button>
        ) : (
          <Button
            variant="outline"
            size="sm"
            onClick={onCreateShortcut}
            disabled={busy}
            aria-label={t('apps.createShortcutAria', { name: app.name })}
          >
            {busy ? <LoaderCircle className="animate-spin" /> : <SquarePlus />}
            {t('apps.createShortcut')}
          </Button>
        )}
      </div>
    </Card>
  );
}
