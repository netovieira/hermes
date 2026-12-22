import {
  File,
  FileArchive,
  FileAudio,
  FileCode,
  FileImage,
  FileSpreadsheet,
  FileText,
  FileVideo,
  Presentation,
  type LucideIcon,
} from 'lucide-react';
import { cn } from '@/lib/utils';

/** Escolhe o ícone do arquivo pela extensão (sem depender de MIME do SO). */
function iconForExtension(extension: string): LucideIcon {
  switch (extension) {
    case 'key':
    case 'ppt':
    case 'pptx':
      return Presentation;
    case 'pdf':
    case 'txt':
    case 'md':
    case 'doc':
    case 'docx':
    case 'rtf':
      return FileText;
    case 'png':
    case 'jpg':
    case 'jpeg':
    case 'gif':
    case 'webp':
    case 'heic':
    case 'svg':
      return FileImage;
    case 'zip':
    case 'tar':
    case 'gz':
    case '7z':
    case 'rar':
      return FileArchive;
    case 'mp4':
    case 'mov':
    case 'mkv':
    case 'webm':
      return FileVideo;
    case 'mp3':
    case 'wav':
    case 'm4a':
    case 'flac':
      return FileAudio;
    case 'xls':
    case 'xlsx':
    case 'csv':
    case 'numbers':
      return FileSpreadsheet;
    case 'ts':
    case 'tsx':
    case 'js':
    case 'swift':
    case 'c':
    case 'cpp':
    case 'h':
    case 'json':
    case 'sh':
      return FileCode;
    default:
      return File;
  }
}

export function FileIcon({ name, className }: { name: string; className?: string }) {
  const extension = name.includes('.') ? (name.split('.').pop()?.toLowerCase() ?? '') : '';
  const Icon = iconForExtension(extension);
  return (
    <span
      className={cn(
        'grid size-10 shrink-0 place-items-center rounded-xl border border-line bg-inset text-ink-soft',
        className,
      )}
      aria-hidden="true"
    >
      <Icon className="size-5" strokeWidth={1.75} />
    </span>
  );
}
