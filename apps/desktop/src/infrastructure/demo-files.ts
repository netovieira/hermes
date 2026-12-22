import type { TransferFile } from '@/domain/transfer/file-transfer';

/**
 * Arquivos de exemplo do modo demonstração (substituídos pelo seletor real do
 * sistema operacional quando a casca nativa existir).
 */
export const DEMO_SHARE_FILES: TransferFile[] = [
  { name: 'Apresentação-Q4.key', sizeBytes: 8_808_038 },
  { name: 'Briefing-cliente.pdf', sizeBytes: 2_411_724 },
  { name: 'Fotos-do-evento.zip', sizeBytes: 148_897_792 },
];

export const DEMO_INCOMING_SIZE_BYTES = 8_808_038;
