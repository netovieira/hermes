import { ChevronDown, Languages } from 'lucide-react';
import { useTranslation } from 'react-i18next';
import { Button } from '@/components/ui/button';
import {
  DropdownMenu,
  DropdownMenuContent,
  DropdownMenuRadioGroup,
  DropdownMenuRadioItem,
  DropdownMenuTrigger,
} from '@/components/ui/dropdown-menu';
import {
  LANGUAGE_LABELS,
  LANGUAGE_SHORT,
  SUPPORTED_LANGUAGES,
  normalizeLanguage,
  type SupportedLanguage,
} from '@/lib/i18n';

/** Seletor de idioma (pt-BR, EN, ES) — aplica imediatamente a toda a interface. */
export function LanguageSwitcher({ className }: { className?: string }) {
  const { t, i18n } = useTranslation();
  const current = normalizeLanguage(i18n.language);

  const handleChange = (value: string) => {
    void i18n.changeLanguage(value as SupportedLanguage);
  };

  return (
    <DropdownMenu>
      <DropdownMenuTrigger asChild>
        <Button
          variant="ghost"
          size="sm"
          className={className ? `w-full justify-between px-2.5 ${className}` : 'w-full justify-between px-2.5'}
          aria-label={t('settings.languageTitle')}
        >
          <span className="flex min-w-0 items-center gap-2">
            <Languages className="size-4 shrink-0" />
            <span className="truncate text-[13px] font-medium text-ink-soft">
              {LANGUAGE_LABELS[current]}
            </span>
          </span>
          <ChevronDown className="size-3.5 shrink-0 text-ink-faint" />
        </Button>
      </DropdownMenuTrigger>
      <DropdownMenuContent side="top" align="start" className="w-[228px]">
        <DropdownMenuRadioGroup value={current} onValueChange={handleChange}>
          {SUPPORTED_LANGUAGES.map((language) => (
            <DropdownMenuRadioItem key={language} value={language}>
              <span className="flex-1">{LANGUAGE_LABELS[language]}</span>
              <span className="font-mono text-[10px] uppercase tracking-wider text-ink-faint">
                {LANGUAGE_SHORT[language]}
              </span>
            </DropdownMenuRadioItem>
          ))}
        </DropdownMenuRadioGroup>
      </DropdownMenuContent>
    </DropdownMenu>
  );
}
