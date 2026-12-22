import type { DeviceId } from '@/domain/discovery/device';

/**
 * Contexto delimitado: Session.
 * Estado da conexão de controle entre a casca Hermes e o servidor no Mac.
 * Vídeo e entrada NÃO passam por aqui — eles ficam no motor nativo.
 */

export type SessionStatus = 'idle' | 'connecting' | 'connected' | 'degraded' | 'closed';

export interface Session {
  id: string;
  deviceId: DeviceId;
  status: SessionStatus;
  protocolVersion: number;
  startedAt: number | null;
}

export const IDLE_SESSION: Session = {
  id: 'idle',
  deviceId: '',
  status: 'idle',
  protocolVersion: 0,
  startedAt: null,
};

/** Só existe sessão utilizável quando o estado é `connected`. */
export function isSessionActive(session: Session | null): session is Session {
  return session !== null && session.status === 'connected';
}
