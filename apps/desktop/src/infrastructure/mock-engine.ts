import type { EngineEvent, HermesEngine, StreamTelemetry, WindowStream } from '@/application/engine';
import {
  canAcceptSessions,
  type Device,
  type DeviceId,
  type PermissionKey,
} from '@/domain/discovery/device';
import { isSessionActive, type Session } from '@/domain/session/session';
import {
  focusWindowInList,
  nextWindowState,
  type AppKind,
  type RemoteWindow,
  type WindowControlAction,
  type WindowId,
} from '@/domain/window/remote-window';
import type { ClipboardPolicy } from '@/domain/clipboard/clipboard';
import {
  advanceTransfer,
  transitionTransfer,
  type FileTransfer,
  type TransferFile,
  type TransferId,
} from '@/domain/transfer/file-transfer';
import type {
  InstalledApp,
  InstalledAppGlyph,
  InstalledAppId,
} from '@/domain/apps/installed-app';
import {
  buildLauncherShortcut,
  shortcutSlug,
  type LauncherShortcut,
} from '@/domain/apps/launcher-shortcut';
import { DEMO_MAC_APPS } from '@/infrastructure/demo-apps';

/**
 * Motor simulado para desenvolver a casca React sem o Mac.
 *
 * Mantém o estado no papel do servidor Sunshine (dispositivos, sessão, janelas,
 * fluxos e transferências) e emite os mesmos eventos que a ponte nativa emitirá.
 * Nada aqui vai para produção: o motor real substitui esta classe pela mesma porta.
 */

const delay = (ms: number) => new Promise<void>((resolve) => setTimeout(resolve, ms));

function createDemoDevice(): Device {
  return {
    id: 'macbook-pro',
    name: 'MacBook Pro de Anthero',
    platform: 'macos',
    endpoint: { host: '192.168.1.42', port: 47989 },
    availability: 'online',
    // Acessibilidade começa pendente para exercitar o onboarding do macOS.
    permissions: { screenRecording: true, accessibility: false },
    capabilities: {
      multiWindow: true,
      clipboardText: true,
      clipboardImage: false,
      fileTransfer: true,
      touchInput: true,
      windowControls: true,
    },
    protocolVersion: 1,
  };
}

/** Catálogo de janelas que o "Mac" devolve ao abrir a sessão. */
function createDemoWindows(): RemoteWindow[] {
  return [
    {
      id: 'win-safari',
      appName: 'Safari',
      appKind: 'browser',
      title: 'Design de janelas no macOS — Artigo',
      bounds: { x: 120, y: 80, width: 1440, height: 900, scaleFactor: 2 },
      state: 'focused',
      layer: 0,
    },
    {
      id: 'win-terminal',
      appName: 'Terminal',
      appKind: 'terminal',
      title: 'hermes — swift build',
      bounds: { x: 240, y: 120, width: 980, height: 620, scaleFactor: 2 },
      state: 'normal',
      layer: 0,
    },
    {
      id: 'win-textedit',
      appName: 'TextEdit',
      appKind: 'editor',
      title: 'Notas da reunião.txt',
      bounds: { x: 180, y: 140, width: 820, height: 760, scaleFactor: 2 },
      state: 'normal',
      layer: 0,
    },
    {
      id: 'win-keynote',
      appName: 'Keynote',
      appKind: 'slides',
      title: 'Apresentação Q4',
      bounds: { x: 200, y: 100, width: 1280, height: 720, scaleFactor: 2 },
      state: 'normal',
      layer: 0,
    },
    {
      id: 'win-finder',
      appName: 'Finder',
      appKind: 'finder',
      title: 'Documentos',
      bounds: { x: 160, y: 160, width: 1040, height: 680, scaleFactor: 2 },
      state: 'minimized',
      layer: 0,
    },
  ];
}

type Timer = ReturnType<typeof setTimeout>;
type Interval = ReturnType<typeof setInterval>;

const MOCK_SHORTCUTS_KEY = 'hermes.demoShortcuts';

/** Cópia dos apps do snapshot para o mock poder mudar `running` sem poluir o módulo. */
function createDemoApps(): InstalledApp[] {
  return DEMO_MAC_APPS.map((app) => ({ ...app }));
}

/** Carrega atalhos simulados salvos no navegador (persistem entre recargas). */
function loadSavedShortcuts(): LauncherShortcut[] {
  if (typeof window === 'undefined') return [];
  try {
    const raw = window.localStorage.getItem(MOCK_SHORTCUTS_KEY);
    if (!raw) return [];
    const parsed: unknown = JSON.parse(raw);
    if (!Array.isArray(parsed)) return [];
    const validIds = new Set(DEMO_MAC_APPS.map((app) => app.id));
    return parsed.filter((item): item is LauncherShortcut => {
      if (typeof item !== 'object' || item === null) return false;
      const candidate = item as Partial<LauncherShortcut>;
      return (
        typeof candidate.appId === 'string' &&
        validIds.has(candidate.appId) &&
        typeof candidate.path === 'string' &&
        typeof candidate.name === 'string'
      );
    });
  } catch {
    // localStorage indisponível ou conteúdo inválido: começa sem atalhos.
    return [];
  }
}

/** Glifo do app → tipo de preview de janela (usado ao abrir um app no mock). */
function windowKindForGlyph(glyph: InstalledAppGlyph): AppKind {
  switch (glyph) {
    case 'browser':
      return 'browser';
    case 'terminal':
      return 'terminal';
    case 'editor':
    case 'notes':
      return 'editor';
    case 'slides':
      return 'slides';
    case 'finder':
    case 'trash':
      return 'finder';
    default:
      return 'generic';
  }
}

/** Relaciona uma janela do mock ao app do catálogo (nomes localizados/legados). */
function windowMatchesApp(window: RemoteWindow, app: InstalledApp): boolean {
  if (app.id === 'special.trash') return window.appName === 'Finder' && window.title === app.name;
  if (app.id === 'com.apple.finder') return window.appName === 'Finder' && window.title !== 'Lixeira';
  if (app.id === 'com.apple.TextEdit') {
    return window.appName === 'TextEdit' || window.appName === 'Editor de Texto';
  }
  return window.appName === app.name;
}

export class MockEngine implements HermesEngine {
  readonly mode = 'mock' as const;

  private listeners = new Set<(event: EngineEvent) => void>();
  private started = false;
  private connectToken = 0;
  private transferSequence = 0;

  private devices: Device[] = [createDemoDevice()];
  private session: Session | null = null;
  private windows: RemoteWindow[] = [];
  private streams: WindowStream[] = [];
  private transfers: FileTransfer[] = [];
  private apps: InstalledApp[] = [];
  private shortcuts: LauncherShortcut[] = loadSavedShortcuts();

  private clipboardPolicy: ClipboardPolicy = { enabled: true, text: true, image: false };

  private timers = new Set<Timer>();
  private transferIntervals = new Map<TransferId, Interval>();
  private telemetryInterval: Interval | null = null;

  async start(): Promise<void> {
    this.started = true;
    this.emit({ type: 'devices', devices: this.devices });
    this.emit({ type: 'session', session: this.session });
    this.emit({ type: 'windows', windows: this.windows });
    this.emit({ type: 'streams', streams: this.streams });
    this.emit({ type: 'transfers', transfers: this.transfers });
    this.emit({ type: 'apps', apps: isSessionActive(this.session) ? this.apps : [] });
    this.emit({ type: 'shortcuts', shortcuts: this.shortcuts });
    this.ensureTelemetry();
  }

  stop(): void {
    this.started = false;
    for (const timer of this.timers) clearTimeout(timer);
    this.timers.clear();
    for (const interval of this.transferIntervals.values()) clearInterval(interval);
    this.transferIntervals.clear();
    if (this.telemetryInterval) {
      clearInterval(this.telemetryInterval);
      this.telemetryInterval = null;
    }
    // Invalida qualquer conexão em andamento.
    this.connectToken += 1;
  }

  subscribe(listener: (event: EngineEvent) => void): () => void {
    this.listeners.add(listener);
    return () => {
      this.listeners.delete(listener);
    };
  }

  private emit(event: EngineEvent): void {
    for (const listener of this.listeners) listener(event);
  }

  /** Agenda algo para depois, limpando o timer sozinho (e no stop()). */
  private schedule(ms: number, task: () => void): void {
    const timer = setTimeout(() => {
      this.timers.delete(timer);
      if (this.started) task();
    }, ms);
    this.timers.add(timer);
  }

  private ensureTelemetry(): void {
    if (this.telemetryInterval || !this.started) return;
    // Amostras de telemetria a cada ~1,2 s, como o motor real faria.
    this.telemetryInterval = setInterval(() => {
      for (const stream of this.streams) {
        const sample: StreamTelemetry = {
          windowId: stream.windowId,
          fps: 60 - Math.round(Math.random() * 2),
          latencyMs: 6 + Math.round(Math.random() * 5),
        };
        this.emit({ type: 'telemetry', sample });
      }
    }, 1200);
  }

  async rescanDevices(): Promise<void> {
    await delay(1400);
    if (!this.started) return;
    this.devices = this.devices.map((device) => ({ ...device, availability: 'online' }));
    this.emit({ type: 'devices', devices: this.devices });
  }

  async requestPermission(deviceId: DeviceId, permission: PermissionKey): Promise<void> {
    await delay(650);
    this.devices = this.devices.map((device) =>
      device.id === deviceId
        ? { ...device, permissions: { ...device.permissions, [permission]: true } }
        : device,
    );
    this.emit({ type: 'devices', devices: this.devices });
  }

  async connect(deviceId: DeviceId): Promise<void> {
    const device = this.devices.find((item) => item.id === deviceId);
    if (!device) throw new Error(`dispositivo não encontrado: ${deviceId}`);
    if (!canAcceptSessions(device)) {
      throw new Error('o Mac ainda não está pronto: verifique as permissões do macOS');
    }

    const token = ++this.connectToken;
    this.session = {
      id: `session-${Date.now()}`,
      deviceId,
      status: 'connecting',
      protocolVersion: device.protocolVersion,
      startedAt: null,
    };
    this.emit({ type: 'session', session: this.session });

    await delay(950);
    if (!this.started || token !== this.connectToken) return;

    this.session = {
      id: this.session?.id ?? `session-${Date.now()}`,
      deviceId,
      status: 'connected',
      protocolVersion: device.protocolVersion,
      startedAt: Date.now(),
    };
    this.windows = createDemoWindows();
    this.apps = createDemoApps();
    this.emit({ type: 'session', session: this.session });
    this.emit({ type: 'windows', windows: this.windows });
    this.emit({ type: 'apps', apps: this.apps });
  }

  async disconnect(): Promise<void> {
    this.connectToken += 1;
    this.session = null;
    this.windows = [];
    this.streams = [];
    this.apps = [];
    this.emit({ type: 'session', session: null });
    this.emit({ type: 'windows', windows: [] });
    this.emit({ type: 'streams', streams: [] });
    this.emit({ type: 'apps', apps: [] });
  }

  async openWindow(windowId: WindowId): Promise<void> {
    const window = this.windows.find((item) => item.id === windowId);
    if (!window) throw new Error(`janela não encontrada: ${windowId}`);
    if (this.streams.some((stream) => stream.windowId === windowId)) return;

    this.streams = [...this.streams, { windowId, startedAt: Date.now() }];
    this.emit({ type: 'streams', streams: this.streams });
    this.emit({
      type: 'telemetry',
      sample: { windowId, fps: 60, latencyMs: 8 },
    });
    this.ensureTelemetry();
  }

  async controlWindow(windowId: WindowId, action: WindowControlAction): Promise<void> {
    if (action === 'close') {
      const closedWindow = this.windows.find((item) => item.id === windowId);
      this.windows = this.windows.filter((item) => item.id !== windowId);
      this.streams = this.streams.filter((stream) => stream.windowId !== windowId);
      // O app da janela fechada deixa de aparecer como "em execução" se não
      // tiver outra janela aberta. Apps sem janela (ex.: menu bar) não mudam.
      this.apps = this.apps.map((app) => {
        if (!closedWindow || !app.running || !windowMatchesApp(closedWindow, app)) return app;
        const stillOpen = this.windows.some((window) => windowMatchesApp(window, app));
        return stillOpen ? app : { ...app, running: false };
      });
      this.emit({ type: 'windows', windows: this.windows });
      this.emit({ type: 'streams', streams: this.streams });
      this.emit({ type: 'apps', apps: this.apps });
      return;
    }

    if (action === 'focus') {
      this.windows = focusWindowInList(this.windows, windowId);
      this.emit({ type: 'windows', windows: this.windows });
      return;
    }

    this.windows = this.windows.map((window) => {
      if (window.id !== windowId) return window;
      const state = nextWindowState(window.state, action);
      return state ? { ...window, state } : window;
    });
    this.emit({ type: 'windows', windows: this.windows });
  }

  async refreshApps(): Promise<void> {
    if (!isSessionActive(this.session)) {
      throw new Error('conecte-se a um Mac para listar os apps instalados');
    }
    await delay(650);
    if (!this.started) return;
    this.emit({ type: 'apps', apps: this.apps });
  }

  async openApp(appId: InstalledAppId): Promise<void> {
    if (!isSessionActive(this.session)) {
      throw new Error('conecte-se a um Mac para abrir apps');
    }

    const app = this.apps.find((item) => item.id === appId);
    if (!app) throw new Error(`app não encontrado: ${appId}`);

    // Já existe janela desse app? Foca (e restaura, se estiver minimizada).
    const existing = this.windows.find((window) => windowMatchesApp(window, app));
    if (existing) {
      this.windows = focusWindowInList(this.windows, existing.id);
    } else {
      const isFinderFamily = app.id === 'com.apple.finder' || app.id === 'special.trash';
      const newWindow: RemoteWindow = {
        id: `win-app-${shortcutSlug(app.id)}`,
        appName: isFinderFamily ? 'Finder' : app.name,
        appKind: windowKindForGlyph(app.glyph),
        title: app.name,
        bounds: { x: 140, y: 100, width: 1120, height: 720, scaleFactor: 2 },
        state: 'normal',
        layer: 0,
      };
      this.windows = focusWindowInList([...this.windows, newWindow], newWindow.id);
    }

    this.apps = this.apps.map((item) =>
      item.id === appId ? { ...item, running: true } : item,
    );
    this.emit({ type: 'windows', windows: this.windows });
    this.emit({ type: 'apps', apps: this.apps });
  }

  async createAppShortcut(appId: InstalledAppId): Promise<LauncherShortcut> {
    if (!isSessionActive(this.session)) {
      throw new Error('conecte-se a um Mac antes de criar atalhos');
    }

    const app = this.apps.find((item) => item.id === appId);
    if (!app) throw new Error(`app não encontrado: ${appId}`);

    const existing = this.shortcuts.find((shortcut) => shortcut.appId === appId);
    if (existing) return existing;

    const device = this.devices.find((item) => item.id === this.session?.deviceId);
    if (!device) throw new Error(`dispositivo não encontrado: ${this.session?.deviceId}`);

    await delay(320);
    if (!this.started) throw new Error('motor parado');

    // No motor real a ponte nativa grava o .desktop em ~/.local/share/applications;
    // aqui só geramos o mesmo descritor e mantemos o estado no navegador.
    const shortcut = buildLauncherShortcut(app, {
      deviceId: device.id,
      deviceName: device.name,
    });
    this.shortcuts = [...this.shortcuts, shortcut];
    this.persistShortcuts();
    this.emit({ type: 'shortcuts', shortcuts: this.shortcuts });
    return shortcut;
  }

  async removeAppShortcut(appId: InstalledAppId): Promise<void> {
    if (!this.shortcuts.some((shortcut) => shortcut.appId === appId)) return;
    await delay(220);
    if (!this.started) return;
    this.shortcuts = this.shortcuts.filter((shortcut) => shortcut.appId !== appId);
    this.persistShortcuts();
    this.emit({ type: 'shortcuts', shortcuts: this.shortcuts });
  }

  private persistShortcuts(): void {
    try {
      window.localStorage.setItem(MOCK_SHORTCUTS_KEY, JSON.stringify(this.shortcuts));
    } catch {
      // Sem localStorage (modo privado/quota): o estado continua só em memória.
    }
  }

  offerTransfer(deviceId: DeviceId, file: TransferFile): Promise<TransferId> {
    const device = this.devices.find((item) => item.id === deviceId);
    if (!device) return Promise.reject(new Error(`dispositivo não encontrado: ${deviceId}`));

    const id = `tr-${++this.transferSequence}`;
    const transfer: FileTransfer = {
      id,
      direction: 'outgoing',
      file,
      peerName: device.name,
      state: 'offered',
      progress: 0,
      createdAt: Date.now(),
    };
    this.pushTransfer(transfer);

    // Simula o destino aceitando e a transferência rodando até o fim.
    this.schedule(1600, () => this.moveTransfer(id, 'accepted'));
    this.schedule(2100, () => {
      this.moveTransfer(id, 'transferring');
      this.startProgress(id, 10);
    });
    return Promise.resolve(id);
  }

  respondToIncoming(transferId: TransferId, accept: boolean): Promise<void> {
    const transfer = this.transfers.find((item) => item.id === transferId);
    if (!transfer || transfer.direction !== 'incoming' || transfer.state !== 'offered') {
      return Promise.resolve();
    }

    if (!accept) {
      this.moveTransfer(transferId, 'declined');
      return Promise.resolve();
    }

    this.moveTransfer(transferId, 'accepted');
    this.schedule(420, () => {
      this.moveTransfer(transferId, 'transferring');
      this.startProgress(transferId, 12, 160);
    });
    return Promise.resolve();
  }

  simulateIncoming(file: TransferFile, peerName: string): void {
    const id = `tr-${++this.transferSequence}`;
    this.pushTransfer({
      id,
      direction: 'incoming',
      file,
      peerName,
      state: 'offered',
      progress: 0,
      createdAt: Date.now(),
    });
  }

  setClipboardPolicy(policy: ClipboardPolicy): void {
    // Fase 3: aqui a ponte nativa enviará a política ao servidor. No mock só guardamos.
    this.clipboardPolicy = policy;
  }

  /** Exposto para diagnóstico/testes; não faz parte da porta. */
  get currentClipboardPolicy(): ClipboardPolicy {
    return this.clipboardPolicy;
  }

  private pushTransfer(transfer: FileTransfer): void {
    this.transfers = [transfer, ...this.transfers];
    this.emit({ type: 'transfers', transfers: this.transfers });
  }

  private updateTransfer(id: TransferId, update: (transfer: FileTransfer) => FileTransfer): void {
    this.transfers = this.transfers.map((item) => (item.id === id ? update(item) : item));
    this.emit({ type: 'transfers', transfers: this.transfers });
  }

  private moveTransfer(id: TransferId, to: 'accepted' | 'declined' | 'transferring'): void {
    this.updateTransfer(id, (transfer) => {
      if (!(to === 'accepted' || to === 'declined' || to === 'transferring')) return transfer;
      try {
        return transitionTransfer(transfer, to);
      } catch {
        // Transição já não é válida (ex.: usuário recusou enquanto o timer rodava).
        return transfer;
      }
    });
  }

  private startProgress(id: TransferId, stepPct: number, stepMs = 180): void {
    const existing = this.transferIntervals.get(id);
    if (existing) clearInterval(existing);

    const interval = setInterval(() => {
      const current = this.transfers.find((item) => item.id === id);
      if (!current || current.state !== 'transferring') {
        clearInterval(interval);
        this.transferIntervals.delete(id);
        return;
      }

      const next = current.progress + stepPct;
      if (next >= 100) {
        clearInterval(interval);
        this.transferIntervals.delete(id);
        this.updateTransfer(id, (transfer) => {
          if (transfer.state !== 'transferring') return transfer;
          return transitionTransfer(advanceTransfer(transfer, 100), 'completed');
        });
      } else {
        this.updateTransfer(id, (transfer) => advanceTransfer(transfer, next));
      }
    }, stepMs);
    this.transferIntervals.set(id, interval);
  }
}
