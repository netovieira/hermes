import {
  createContext,
  useCallback,
  useContext,
  useEffect,
  useMemo,
  useState,
  type ReactNode,
} from 'react';
import { DEFAULT_CLIPBOARD_POLICY, type ClipboardPolicy } from '@/domain/clipboard/clipboard';

/**
 * Preferências da casca Hermes (persistidas em localStorage).
 * O clipboard compartilhado pode ser desligado — a área de transferência pode
 * conter senhas e dados sensíveis (Fase 3 depende desta política).
 */

const STORAGE_KEYS = {
  clipboard: 'hermes.clipboard-policy',
  deviceName: 'hermes.device-name',
  reduceMotion: 'hermes.reduce-motion',
} as const;

interface SettingsContextValue {
  clipboardPolicy: ClipboardPolicy;
  setClipboardEnabled: (enabled: boolean) => void;
  deviceName: string;
  setDeviceName: (name: string) => void;
  reduceMotion: boolean;
  setReduceMotion: (reduce: boolean) => void;
}

const SettingsContext = createContext<SettingsContextValue | null>(null);

function readClipboardPolicy(): ClipboardPolicy {
  try {
    const raw = localStorage.getItem(STORAGE_KEYS.clipboard);
    if (!raw) return DEFAULT_CLIPBOARD_POLICY;
    const parsed: unknown = JSON.parse(raw);
    if (typeof parsed !== 'object' || parsed === null) return DEFAULT_CLIPBOARD_POLICY;
    const value = parsed as Partial<ClipboardPolicy>;
    return {
      enabled: value.enabled === true,
      text: value.text !== false,
      image: value.image === true,
    };
  } catch {
    return DEFAULT_CLIPBOARD_POLICY;
  }
}

function readDeviceName(): string {
  try {
    return localStorage.getItem(STORAGE_KEYS.deviceName) ?? '';
  } catch {
    return '';
  }
}

function readReduceMotion(): boolean {
  try {
    const stored = localStorage.getItem(STORAGE_KEYS.reduceMotion);
    if (stored === 'true') return true;
    if (stored === 'false') return false;
  } catch {
    // localStorage indisponível: segue a preferência do sistema.
  }
  return typeof window !== 'undefined' && window.matchMedia('(prefers-reduced-motion: reduce)').matches;
}

export function SettingsProvider({ children }: { children: ReactNode }) {
  const [clipboardPolicy, setClipboardPolicy] = useState<ClipboardPolicy>(readClipboardPolicy);
  const [deviceName, setDeviceNameState] = useState<string>(readDeviceName);
  const [reduceMotion, setReduceMotionState] = useState<boolean>(readReduceMotion);

  useEffect(() => {
    try {
      localStorage.setItem(STORAGE_KEYS.clipboard, JSON.stringify(clipboardPolicy));
    } catch {
      // Sem persistência: a preferência vale só para esta execução.
    }
  }, [clipboardPolicy]);

  useEffect(() => {
    document.documentElement.dataset.reduceMotion = String(reduceMotion);
  }, [reduceMotion]);

  const setClipboardEnabled = useCallback((enabled: boolean) => {
    setClipboardPolicy((previous) => ({ ...previous, enabled }));
  }, []);

  const setDeviceName = useCallback((name: string) => {
    setDeviceNameState(name);
    try {
      localStorage.setItem(STORAGE_KEYS.deviceName, name);
    } catch {
      // idem: sem persistência.
    }
  }, []);

  const setReduceMotion = useCallback((reduce: boolean) => {
    setReduceMotionState(reduce);
    try {
      localStorage.setItem(STORAGE_KEYS.reduceMotion, String(reduce));
    } catch {
      // idem: sem persistência.
    }
  }, []);

  const value = useMemo<SettingsContextValue>(
    () => ({
      clipboardPolicy,
      setClipboardEnabled,
      deviceName,
      setDeviceName,
      reduceMotion,
      setReduceMotion,
    }),
    [clipboardPolicy, setClipboardEnabled, deviceName, setDeviceName, reduceMotion, setReduceMotion],
  );

  return <SettingsContext.Provider value={value}>{children}</SettingsContext.Provider>;
}

export function useSettings(): SettingsContextValue {
  const context = useContext(SettingsContext);
  if (!context) throw new Error('useSettings precisa estar dentro de <SettingsProvider>');
  return context;
}
