import type { InstalledApp, InstalledAppId } from './installed-app';

/**
 * Atalho no menu de aplicativos do Linux (arquivo `.desktop`, padrão freedesktop).
 * O cliente nativo grava em `$XDG_DATA_HOME/applications` (padrão
 * `~/.local/share/applications`) e roda `update-desktop-database` quando disponível.
 *
 * O comando do atalho chama o cliente Hermes apontando para o Mac e o app:
 *   hermes --device <deviceId> --app <appId>
 * Assim o atalho é só uma porta de entrada: o motor nativo (Moonlight forkado)
 * continua sendo quem conecta e abre a janela.
 */

export interface LauncherShortcut {
  appId: InstalledAppId;
  fileName: string;
  /** Caminho do arquivo `.desktop` (absoluto no motor real; com `~` no mock). */
  path: string;
  name: string;
  /** Linha `Exec=` já com os argumentos entre aspas quando necessário. */
  execLine: string;
  content: string;
  createdAt: number;
}

export interface ShortcutTarget {
  deviceId: string;
  deviceName: string;
  /** Executável do cliente Hermes (padrão: `hermes`). */
  executable?: string;
  /** Diretório do menu de aplicativos (padrão: `~/.local/share/applications`). */
  applicationsDir?: string;
  /** Nome do ícone no tema hicolor (padrão: `hermes`). */
  icon?: string;
}

/** Converte texto em slug ASCII seguro para nome de arquivo. */
export function shortcutSlug(value: string): string {
  const slug = value
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '')
    .replace(/[^a-zA-Z0-9]+/g, '-')
    .replace(/^-+|-+$/g, '')
    .toLowerCase();
  return slug || 'app';
}

/**
 * Escapa um argumento para a chave `Exec=` do Desktop Entry.
 * A especificação pede aspas duplas quando há espaços/caracteres reservados e
 * escape com `\` para `"`, `` ` ``, `$` e `\`.
 */
export function quoteExecArg(arg: string): string {
  if (/^[A-Za-z0-9_.,:@%+=/-]+$/.test(arg)) return arg;
  return `"${arg.replace(/(["`$\\])/g, '\\$1')}"`;
}

/** Remove quebras de linha e espaços repetidos de um valor de linha única. */
function singleLine(value: string): string {
  return value.replace(/\s+/g, ' ').trim();
}

/**
 * Monta o `.desktop` de um app do Mac no menu do Linux.
 * Função pura: o `MockEngine` usa para simular e o cliente nativo usa para gravar.
 */
export function buildLauncherShortcut(app: InstalledApp, target: ShortcutTarget): LauncherShortcut {
  const executable = target.executable ?? 'hermes';
  const icon = target.icon ?? 'hermes';
  const fileName = `hermes-${shortcutSlug(target.deviceId)}-${shortcutSlug(app.id)}.desktop`;
  const applicationsDir = target.applicationsDir ?? '~/.local/share/applications';
  const path = `${applicationsDir.replace(/\/+$/, '')}/${fileName}`;

  const execLine = [
    quoteExecArg(executable),
    '--device',
    quoteExecArg(target.deviceId),
    '--app',
    quoteExecArg(app.id),
  ].join(' ');

  const name = singleLine(`${app.name} — ${target.deviceName}`);
  const comment = singleLine(`Abrir ${app.name} no ${target.deviceName} via Hermes`);

  const content = [
    '[Desktop Entry]',
    'Type=Application',
    'Version=1.0',
    `Name=${name}`,
    `Comment=${comment}`,
    `Exec=${execLine}`,
    `Icon=${singleLine(icon)}`,
    'Terminal=false',
    'Categories=Network;RemoteAccess;',
    'StartupNotify=true',
    'StartupWMClass=Hermes',
    '',
  ].join('\n');

  return {
    appId: app.id,
    fileName,
    path,
    name,
    execLine,
    content,
    createdAt: Date.now(),
  };
}
