/**
 * Contexto delimitado: Device Discovery.
 * Modela os Macs (e dispositivos) visíveis na rede, sua presença, permissões e capacidades.
 */

export type DeviceId = string;

export interface DeviceEndpoint {
  host: string;
  port: number;
}

/** Capacidades negociadas no handshake do protocolo estendido. */
export interface DeviceCapabilities {
  multiWindow: boolean;
  clipboardText: boolean;
  clipboardImage: boolean;
  fileTransfer: boolean;
  touchInput: boolean;
  windowControls: boolean;
}

/** Permissões do macOS exigidas pelo servidor Hermes. */
export interface DevicePermissions {
  screenRecording: boolean;
  accessibility: boolean;
}

export type PermissionKey = keyof DevicePermissions;

export type DeviceAvailability = 'online' | 'offline';

export interface Device {
  id: DeviceId;
  name: string;
  platform: 'macos';
  endpoint: DeviceEndpoint;
  availability: DeviceAvailability;
  permissions: DevicePermissions;
  capabilities: DeviceCapabilities;
  protocolVersion: number;
}

/**
 * Regra de domínio: o servidor só aceita sessão com o Mac online e com as duas
 * permissões do macOS ativas (gravação de tela + acessibilidade).
 */
export function canAcceptSessions(device: Device): boolean {
  return (
    device.availability === 'online' &&
    device.permissions.screenRecording &&
    device.permissions.accessibility
  );
}

/** Lista as permissões ainda pendentes de um dispositivo. */
export function pendingPermissions(device: Device): PermissionKey[] {
  const pending: PermissionKey[] = [];
  if (!device.permissions.screenRecording) pending.push('screenRecording');
  if (!device.permissions.accessibility) pending.push('accessibility');
  return pending;
}
