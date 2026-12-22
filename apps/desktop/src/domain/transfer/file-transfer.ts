/**
 * Contexto delimitado: Transfer (Compartilhar com Hermes).
 * Máquina de estados de uma oferta de arquivo. Invariante central do plano:
 * NENHUM byte é transferido antes de o destino aceitar.
 */

export type TransferId = string;

export type TransferDirection = 'outgoing' | 'incoming';

export type TransferState =
  | 'offered'
  | 'accepted'
  | 'declined'
  | 'transferring'
  | 'completed'
  | 'failed';

export interface TransferFile {
  name: string;
  sizeBytes: number;
}

export interface FileTransfer {
  id: TransferId;
  direction: TransferDirection;
  file: TransferFile;
  peerName: string;
  state: TransferState;
  /** 0–100. Só avança em `transferring`. */
  progress: number;
  createdAt: number;
}

const ALLOWED_TRANSITIONS: Record<TransferState, readonly TransferState[]> = {
  offered: ['accepted', 'declined'],
  accepted: ['transferring'],
  declined: [],
  transferring: ['completed', 'failed'],
  completed: [],
  failed: [],
};

export function canTransition(from: TransferState, to: TransferState): boolean {
  return ALLOWED_TRANSITIONS[from].includes(to);
}

/** Estado terminal: nenhuma transição sai daqui. */
export function isTransferSettled(transfer: FileTransfer): boolean {
  return (
    transfer.state === 'declined' || transfer.state === 'completed' || transfer.state === 'failed'
  );
}

/**
 * Aplica uma transição validada pela máquina de estados.
 * Lança erro em transição inválida — protege a invariante de aceite.
 */
export function transitionTransfer(transfer: FileTransfer, to: TransferState): FileTransfer {
  if (!canTransition(transfer.state, to)) {
    throw new Error(`transição inválida de transferência: ${transfer.state} → ${to}`);
  }
  return {
    ...transfer,
    state: to,
    progress: to === 'completed' ? 100 : transfer.progress,
  };
}

/** Atualiza o progresso só durante `transferring` (nunca antes do aceite). */
export function advanceTransfer(transfer: FileTransfer, progress: number): FileTransfer {
  if (transfer.state !== 'transferring') {
    return transfer;
  }
  return { ...transfer, progress: Math.min(100, Math.max(transfer.progress, progress)) };
}

/** Bytes já transferidos, para o texto de progresso. */
export function transferredBytes(transfer: FileTransfer): number {
  return Math.round((transfer.file.sizeBytes * transfer.progress) / 100);
}
