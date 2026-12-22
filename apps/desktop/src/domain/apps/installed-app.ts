/**
 * Contexto delimitado: App Catalog.
 * Apps instalados no Mac (aplicativos, sistema, utilitários, Finder e Lixeira).
 * O catálogo vem do Mac conectado; a casca só usa nomes, caminhos e ids para
 * listar, abrir no Mac e gerar atalhos no menu do Linux.
 */

export type InstalledAppId = string;

/** Origem do item no Mac: pasta de aplicativos, sistema ou local especial. */
export type InstalledAppSource = 'applications' | 'system' | 'special';

/** Categoria funcional exibida na tela e usada nos filtros. */
export type InstalledAppCategory =
  | 'browser'
  | 'communication'
  | 'media'
  | 'games'
  | 'development'
  | 'productivity'
  | 'utilities'
  | 'system'
  | 'emulator'
  | 'special'
  | 'other';

/**
 * Família visual do glifo (ícone neutro Lucide). Não é o ícone real do app:
 * assets de marca ficam fora do repositório; o motor nativo pode fornecer o
 * ícone original do Mac no futuro.
 */
export type InstalledAppGlyph =
  | 'generic'
  | 'browser'
  | 'settings'
  | 'store'
  | 'finder'
  | 'trash'
  | 'phone'
  | 'game'
  | 'emulator'
  | 'code'
  | 'terminal'
  | 'editor'
  | 'slides'
  | 'mail'
  | 'message'
  | 'calendar'
  | 'photo'
  | 'music'
  | 'video'
  | 'weather'
  | 'map'
  | 'notes'
  | 'reminder'
  | 'clock'
  | 'home'
  | 'security'
  | 'network'
  | 'disk'
  | 'book'
  | 'calculator'
  | 'utility';

export interface InstalledApp {
  /** Bundle id quando existe; caso contrário um id estável do catálogo. */
  id: InstalledAppId;
  name: string;
  bundleId: string | null;
  /** Caminho no Mac (ou `~/.Trash` no caso da Lixeira). */
  path: string;
  version: string | null;
  category: InstalledAppCategory;
  source: InstalledAppSource;
  glyph: InstalledAppGlyph;
  /** Em execução no Mac no momento em que o catálogo foi lido. */
  running: boolean;
}

/** Filtros da tela de apps: origem + a fatia transversal de emuladores. */
export type AppCatalogFilter = 'all' | 'applications' | 'system' | 'emulators' | 'special';

/** Predicado de filtro do catálogo (Emuladores é por categoria; o resto, por origem). */
export function matchesAppFilter(app: InstalledApp, filter: AppCatalogFilter): boolean {
  switch (filter) {
    case 'all':
      return true;
    case 'emulators':
      return app.category === 'emulator';
    case 'applications':
      return app.source === 'applications' && app.category !== 'emulator';
    case 'system':
      return app.source === 'system' && app.category !== 'emulator';
    case 'special':
      return app.source === 'special';
  }
}

/** Texto de busca normalizado: sem acentos, minúsculo, busca em nome/id/caminho. */
export function appMatchesQuery(app: InstalledApp, query: string): boolean {
  const normalized = query
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '')
    .trim()
    .toLowerCase();
  if (!normalized) return true;
  const haystack = [app.name, app.bundleId ?? '', app.path, app.category, app.glyph]
    .join(' ')
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '')
    .toLowerCase();
  return normalized.split(/\s+/).every((term) => haystack.includes(term));
}
