import type { Device, DeviceId, PermissionKey } from '@/domain/discovery/device';
import type { Session } from '@/domain/session/session';
import type {
  RemoteWindow,
  WindowControlAction,
  WindowId,
} from '@/domain/window/remote-window';
import type { ClipboardPolicy } from '@/domain/clipboard/clipboard';
import type { FileTransfer, TransferFile, TransferId } from '@/domain/transfer/file-transfer';
import type { InstalledApp, InstalledAppId } from '@/domain/apps/installed-app';
import type { LauncherShortcut } from '@/domain/apps/launcher-shortcut';

/**
 * Porta do motor (plano de controle).
 *
 * O motor real (fork do Sunshine/Moonlight) implementará esta interface através
 * de uma ponte/processo. Vídeo, decode, render e captura de entrada NÃO passam
 * por aqui: só o que a casca React precisa para descobrir, listar, controlar
 * janelas, apps instalados, atalhos, clipboard e transferências.
 *
 * Hoje existe uma única implementação, `MockEngine` (dados simulados), para
 * desenvolver e validar a interface sem o Mac.
 */

export interface WindowStream {
  windowId: WindowId;
  startedAt: number;
}

export interface StreamTelemetry {
  windowId: WindowId;
  fps: number;
  latencyMs: number;
}

export type EngineEvent =
  | { type: 'devices'; devices: Device[] }
  | { type: 'session'; session: Session | null }
  | { type: 'windows'; windows: RemoteWindow[] }
  | { type: 'streams'; streams: WindowStream[] }
  | { type: 'telemetry'; sample: StreamTelemetry }
  | { type: 'transfers'; transfers: FileTransfer[] }
  | { type: 'apps'; apps: InstalledApp[] }
  | { type: 'shortcuts'; shortcuts: LauncherShortcut[] };

export interface HermesEngine {
  /** `mock` = dados simulados; `native` = ponte real com o motor. */
  readonly mode: 'mock' | 'native';

  start(): Promise<void>;
  stop(): void;
  subscribe(listener: (event: EngineEvent) => void): () => void;

  /** Procura Macs com Hermes na rede local. */
  rescanDevices(): Promise<void>;

  /**
   * Pede a permissão do macOS (dispara o diálogo do sistema ou abre Ajustes).
   * O motor real só marca como concedida quando o TCC confirmar; o mock simula
   * o clique do usuário nos Ajustes após um instante.
   */
  requestPermission(deviceId: DeviceId, permission: PermissionKey): Promise<void>;

  connect(deviceId: DeviceId): Promise<void>;
  disconnect(): Promise<void>;

  openWindow(windowId: WindowId): Promise<void>;
  /** Focar, minimizar, restaurar ou fechar (no Mac) uma janela remota. */
  controlWindow(windowId: WindowId, action: WindowControlAction): Promise<void>;

  /** Relê o catálogo de apps instalados no Mac conectado (inclui Finder e Lixeira). */
  refreshApps(): Promise<void>;
  /** Abre (ou traz para frente) um app no Mac, criando uma janela no catálogo. */
  openApp(appId: InstalledAppId): Promise<void>;
  /**
   * Cria um atalho `.desktop` no menu de aplicativos do Linux cliente
   * (`~/.local/share/applications`), apontando para este Mac e o app escolhido.
   * O motor real grava o arquivo; o mock simula e devolve o mesmo descritor.
   */
  createAppShortcut(appId: InstalledAppId): Promise<LauncherShortcut>;
  /** Remove um atalho `.desktop` criado pelo Hermes para o app. */
  removeAppShortcut(appId: InstalledAppId): Promise<void>;

  offerTransfer(deviceId: DeviceId, file: TransferFile): Promise<TransferId>;
  respondToIncoming(transferId: TransferId, accept: boolean): Promise<void>;

  setClipboardPolicy(policy: ClipboardPolicy): void;

  /**
   * Auxiliar exclusivo do modo demonstração: injeta um pedido de recebimento
   * vindo de outro dispositivo. Ausente no motor real.
   */
  simulateIncoming?(file: TransferFile, peerName: string): void;
}
