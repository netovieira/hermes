import {
  Check,
  Clipboard,
  Languages,
  Laptop,
  TriangleAlert,
  Waves,
  type LucideIcon,
} from 'lucide-react';
import { useTranslation } from 'react-i18next';
import { useHermes } from '@/application/hermes-context';
import { useSettings } from '@/application/settings-context';
import { Badge } from '@/components/ui/badge';
import { Card } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Separator } from '@/components/ui/separator';
import { Switch } from '@/components/ui/switch';
import { PageHeader } from '@/components/composed/page-header';
import { StatusDot } from '@/components/composed/status-dot';
import { HermesMark } from '@/components/brand/hermes-brand';
import {
  LANGUAGE_LABELS,
  LANGUAGE_SHORT,
  SUPPORTED_LANGUAGES,
  normalizeLanguage,
} from '@/lib/i18n';
import { cn } from '@/lib/utils';

/** Tile de ícone dos blocos de configuração. */
function SettingIcon({ icon: Icon }: { icon: LucideIcon }) {
  return (
    <span
      className="grid size-9 shrink-0 place-items-center rounded-xl border border-line bg-inset text-ink-soft"
      aria-hidden="true"
    >
      <Icon className="size-[18px]" strokeWidth={1.75} />
    </span>
  );
}

function AboutRow({ label, value, mono = false }: { label: string; value: string; mono?: boolean }) {
  return (
    <div className="flex items-baseline justify-between gap-4 text-[13px]">
      <dt className="text-ink-muted">{label}</dt>
      <dd className={cn('text-right text-ink', mono && 'font-mono text-xs tabular')}>{value}</dd>
    </div>
  );
}

/** Preferências: clipboard (com aviso), idioma, nome do dispositivo, movimento e sobre. */
export function SettingsScreen() {
  const { t, i18n } = useTranslation();
  const { engineMode } = useHermes();
  const {
    clipboardPolicy,
    setClipboardEnabled,
    deviceName,
    setDeviceName,
    reduceMotion,
    setReduceMotion,
  } = useSettings();
  const currentLanguage = normalizeLanguage(i18n.language);

  return (
    <div className="space-y-6">
      <PageHeader
        kicker={t('nav.settings')}
        title={t('settings.title')}
        description={t('settings.subtitle')}
      />

      <div className="max-w-2xl space-y-4">
        {/* Clipboard compartilhado — pode ser desligado por conter dados sensíveis */}
        <Card className="p-5">
          <div className="flex items-start justify-between gap-4">
            <div className="flex items-start gap-3">
              <SettingIcon icon={Clipboard} />
              <div>
                <Label htmlFor="clipboard-toggle" className="text-sm font-semibold">
                  {t('settings.clipboardTitle')}
                </Label>
                <p className="mt-1 text-[13px] leading-relaxed text-ink-muted">
                  {t('settings.clipboardDesc')}
                </p>
              </div>
            </div>
            <Switch
              id="clipboard-toggle"
              checked={clipboardPolicy.enabled}
              onCheckedChange={setClipboardEnabled}
            />
          </div>

          <div className="mt-4 flex items-start gap-2.5 rounded-xl border border-warn/20 bg-warn/10 p-3 text-xs leading-relaxed text-warn">
            <TriangleAlert className="mt-0.5 size-4 shrink-0" aria-hidden="true" />
            <p>{t('settings.clipboardWarning')}</p>
          </div>

          <p className="mt-3 flex items-center gap-2 text-xs text-ink-muted" aria-live="polite">
            <StatusDot tone={clipboardPolicy.enabled ? 'hermes' : 'muted'} />
            {clipboardPolicy.enabled ? t('settings.clipboardOn') : t('settings.clipboardOff')}
          </p>
        </Card>

        {/* Idioma */}
        <Card className="p-5">
          <div className="flex items-start gap-3">
            <SettingIcon icon={Languages} />
            <div>
              <h2 className="text-sm font-semibold text-ink">{t('settings.languageTitle')}</h2>
              <p className="mt-1 text-[13px] text-ink-muted">{t('settings.languageDesc')}</p>
            </div>
          </div>
          <div
            className="mt-4 grid gap-2 sm:grid-cols-3"
            role="radiogroup"
            aria-label={t('settings.languageTitle')}
          >
            {SUPPORTED_LANGUAGES.map((language) => {
              const selected = currentLanguage === language;
              return (
                <button
                  key={language}
                  type="button"
                  role="radio"
                  aria-checked={selected}
                  onClick={() => void i18n.changeLanguage(language)}
                  className={cn(
                    'flex cursor-pointer items-center justify-between gap-2 rounded-xl border px-3 py-2.5 text-left transition-colors duration-150',
                    selected
                      ? 'border-hermes/50 bg-hermes/5'
                      : 'border-line bg-raised/40 hover:border-line-strong',
                  )}
                >
                  <span className="min-w-0">
                    <span className="block truncate text-[13px] font-medium text-ink">
                      {LANGUAGE_LABELS[language]}
                    </span>
                    <span className="mt-0.5 block font-mono text-[10px] uppercase tracking-wider text-ink-faint">
                      {LANGUAGE_SHORT[language]}
                    </span>
                  </span>
                  {selected && (
                    <Check className="size-4 shrink-0 text-hermes-soft" aria-hidden="true" />
                  )}
                </button>
              );
            })}
          </div>
        </Card>

        {/* Nome do dispositivo */}
        <Card className="p-5">
          <div className="flex items-start gap-3">
            <SettingIcon icon={Laptop} />
            <div className="min-w-0 flex-1">
              <Label htmlFor="device-name" className="text-sm font-semibold">
                {t('settings.deviceNameTitle')}
              </Label>
              <p className="mt-1 text-[13px] text-ink-muted">{t('settings.deviceNameDesc')}</p>
              <Input
                id="device-name"
                className="mt-3 max-w-sm"
                value={deviceName}
                onChange={(event) => setDeviceName(event.target.value)}
                placeholder={t('settings.deviceNamePlaceholder')}
                maxLength={64}
                autoComplete="off"
              />
            </div>
          </div>
        </Card>

        {/* Movimento */}
        <Card className="p-5">
          <div className="flex items-start justify-between gap-4">
            <div className="flex items-start gap-3">
              <SettingIcon icon={Waves} />
              <div>
                <Label htmlFor="motion-toggle" className="text-sm font-semibold">
                  {t('settings.motionTitle')}
                </Label>
                <p className="mt-1 text-[13px] leading-relaxed text-ink-muted">
                  {t('settings.motionDesc')}
                </p>
              </div>
            </div>
            <Switch id="motion-toggle" checked={reduceMotion} onCheckedChange={setReduceMotion} />
          </div>
        </Card>

        {/* Sobre */}
        <Card className="p-5">
          <div className="flex flex-wrap items-center gap-3">
            <HermesMark size="lg" />
            <div className="min-w-0">
              <p className="font-display text-base font-bold tracking-tight text-ink">Hermes</p>
              <p className="text-xs text-ink-muted">{t('brand.tagline')}</p>
            </div>
            <Badge variant="outline" className="ml-auto">
              {t('brand.ecosystem')}
            </Badge>
          </div>
          <Separator className="my-4" />
          <dl className="grid gap-3 sm:grid-cols-2 sm:gap-x-8">
            <AboutRow label={t('settings.aboutVersion')} value="0.1.0" mono />
            <AboutRow
              label={t('settings.aboutEngine')}
              value={engineMode === 'mock' ? t('brand.demoBadge') : 'Sunshine + Moonlight'}
            />
            <AboutRow label={t('settings.aboutLicense')} value="GPL-3.0-or-later" mono />
            <AboutRow label={t('settings.aboutEcosystem')} value="THEROVERSE" />
          </dl>
        </Card>
      </div>
    </div>
  );
}
