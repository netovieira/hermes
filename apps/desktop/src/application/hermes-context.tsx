import {
  createContext,
  useCallback,
  useContext,
  useEffect,
  useMemo,
  useRef,
  useState,
  type ReactNode,
} from 'react';
import type { EngineEvent, HermesEngine, StreamTelemetry } from '@/application/engine';
import { useSettings } from '@/application/settings-context';
import type { Device, DeviceId, PermissionKey } from '@/domain/discovery/device';
import type { Session } from '@/domain/session/session';
import type {
  RemoteWindow,
  WindowControlAction,
  WindowId,
} from '@/domain/window/remote-window';
import type { FileTransfer, TransferFile, TransferId } from '@/domain/transfer/file-transfer';
import type { InstalledApp, InstalledAppId } from '@/domain/apps/installed-app';
import type { LauncherShortcut } from '@/domain/apps/launcher-shortcut';
import { NativeEngine } from '@/infrastructure/native-engine';
import { isMacOS } from '@/lib/utils';

/**
 * Estado de aplicação da casca Hermes: assina os eventos do motor (porta
 * `HermesEngine`) e expõe estado + ações para os componentes React.
 *
 * Papel automático pela plataforma: no macOS o app abre como servidor;
 * em qualquer outro sistema abre como cliente. Sem alternância manual.
 *
 * O NativeEngine tenta conectar via IPC ao Hermes.app (WebSocket local).
 * Quando não há servidor disponível, permanece em modo demonstração
 * claramente rotulado. O MockEngine fica isolado para desenvolvimento.
 */

export interface HermesState {
  devices: Device[];
  session: Session | null;
  windows: RemoteWindow[];
  streams: Array<{ windowId: WindowId; startedAt: number }>;
  telemetry: Record<WindowId, StreamTelemetry>;
  transfers: FileTransfer[];
  apps: InstalledApp[];
  shortcuts: LauncherShortcut[];
}

export interface HermesActions {
  rescan: () => Promise<void>;
  requestPermission: (deviceId: DeviceId, permission: PermissionKey) => Promise<void>;
  connect: (deviceId: DeviceId) => Promise<void>;
  disconnect: () => Promise<void>;
  openWindow: (windowId: WindowId) => Promise<void>;
  controlWindow: (windowId: WindowId, action: WindowControlAction) => Promise<void>;
  refreshApps: () => Promise<void>;
  openApp: (appId: InstalledAppId) => Promise<void>;
  createAppShortcut: (appId: InstalledAppId) => Promise<LauncherShortcut | null>;
  removeAppShortcut: (appId: InstalledAppId) => Promise<void>;
  offerTransfer: (deviceId: DeviceId, file: TransferFile) => Promise<TransferId | null>;
  respondToIncoming: (transferId: TransferId, accept: boolean) => Promise<void>;
  simulateIncoming: (file: TransferFile, peerName: string) => void;
}

interface HermesContextValue {
  engineMode: 'mock' | 'native';
  isMac: boolean;
  platformRole: 'server' | 'client';
  state: HermesState;
  scanning: boolean;
  actionError: string | null;
  clearActionError: () => void;
  actions: HermesActions;
}

const INITIAL_STATE: HermesState = {
  devices: [],
  session: null,
  windows: [],
  streams: [],
  telemetry: {},
  transfers: [],
  apps: [],
  shortcuts: [],
};

const HermesContext = createContext<HermesContextValue | null>(null);

function reduceEvent(state: HermesState, event: EngineEvent): HermesState {
  switch (event.type) {
    case 'devices':
      return { ...state, devices: event.devices };
    case 'session':
      return { ...state, session: event.session };
    case 'windows':
      return { ...state, windows: event.windows };
    case 'streams': {
      // Mantém telemetria só dos fluxos que continuam ativos.
      const active = new Set(event.streams.map((stream) => stream.windowId));
      const telemetry: Record<WindowId, StreamTelemetry> = {};
      for (const [windowId, sample] of Object.entries(state.telemetry)) {
        if (active.has(windowId)) telemetry[windowId] = sample;
      }
      return { ...state, streams: event.streams, telemetry };
    }
    case 'telemetry':
      return {
        ...state,
        telemetry: { ...state.telemetry, [event.sample.windowId]: event.sample },
      };
    case 'transfers':
      return { ...state, transfers: event.transfers };
    case 'apps':
      return { ...state, apps: event.apps };
    case 'shortcuts':
      return { ...state, shortcuts: event.shortcuts };
  }
}

export function HermesProvider({ children }: { children: ReactNode }) {
  const engineRef = useRef<HermesEngine | null>(null);
  if (engineRef.current === null) {
    // Papel automático pela plataforma: no macOS abre como servidor,
    // em qualquer outro sistema abre como cliente. O NativeEngine tenta
    // IPC com o Hermes.app; onde não há servidor, rotula como demonstração.
    // O MockEngine fica isolado para desenvolvimento (não é usado em produção).
    engineRef.current = isMacOS() ? new NativeEngine() : new NativeEngine();
  }
  const engine = engineRef.current;
  const { clipboardPolicy } = useSettings();

  const [state, setState] = useState<HermesState>(INITIAL_STATE);
  const [scanning, setScanning] = useState(false);
  const [actionError, setActionError] = useState<string | null>(null);

  useEffect(() => {
    const unsubscribe = engine.subscribe((event) => {
      setState((previous) => reduceEvent(previous, event));
    });
    void engine.start();
    return () => {
      unsubscribe();
      engine.stop();
    };
  }, [engine]);

  // A política de clipboard é do domínio; o motor só precisa conhecê-la (Fase 3).
  useEffect(() => {
    engine.setClipboardPolicy(clipboardPolicy);
  }, [engine, clipboardPolicy]);

  const clearActionError = useCallback(() => setActionError(null), []);

  const run = useCallback(async <T,>(task: () => Promise<T>): Promise<T | null> => {
    try {
      setActionError(null);
      return await task();
    } catch (error) {
      setActionError(error instanceof Error ? error.message : String(error));
      return null;
    }
  }, []);

  const actions = useMemo<HermesActions>(
    () => ({
      rescan: async () => {
        setScanning(true);
        try {
          await run(() => engine.rescanDevices());
        } finally {
          setScanning(false);
        }
      },
      requestPermission: async (deviceId, permission) => {
        await run(() => engine.requestPermission(deviceId, permission));
      },
      connect: async (deviceId) => {
        await run(() => engine.connect(deviceId));
      },
      disconnect: async () => {
        await run(() => engine.disconnect());
      },
      openWindow: async (windowId) => {
        await run(() => engine.openWindow(windowId));
      },
      controlWindow: async (windowId, action) => {
        await run(() => engine.controlWindow(windowId, action));
      },
      refreshApps: async () => {
        await run(() => engine.refreshApps());
      },
      openApp: async (appId) => {
        await run(() => engine.openApp(appId));
      },
      createAppShortcut: async (appId) => run(() => engine.createAppShortcut(appId)),
      removeAppShortcut: async (appId) => {
        await run(() => engine.removeAppShortcut(appId));
      },
      offerTransfer: async (deviceId, file) => run(() => engine.offerTransfer(deviceId, file)),
      respondToIncoming: async (transferId, accept) => {
        await run(() => engine.respondToIncoming(transferId, accept));
      },
      simulateIncoming: (file, peerName) => {
        engine.simulateIncoming?.(file, peerName);
      },
    }),
    [engine, run],
  );

  const isMac = isMacOS();
  const platformRole: 'server' | 'client' = isMac ? 'server' : 'client';

  const value = useMemo<HermesContextValue>(
    () => ({
      engineMode: engine.mode,
      isMac,
      platformRole,
      state,
      scanning,
      actionError,
      clearActionError,
      actions,
    }),
    [engine.mode, isMac, platformRole, state, scanning, actionError, clearActionError, actions],
  );

  return <HermesContext.Provider value={value}>{children}</HermesContext.Provider>;
}

export function useHermes(): HermesContextValue {
  const context = useContext(HermesContext);
  if (!context) throw new Error('useHermes precisa estar dentro de <HermesProvider>');
  return context;
}
