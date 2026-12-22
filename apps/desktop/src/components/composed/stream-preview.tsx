import { Folder } from 'lucide-react';
import type { ReactNode } from 'react';
import { useTranslation } from 'react-i18next';
import type { RemoteWindow } from '@/domain/window/remote-window';
import { HermesGlyph } from '@/components/brand/hermes-brand';

/**
 * Pré-visualização SIMULADA do conteúdo da janela remota enquanto o motor real
 * não está conectado. São wireframes neutros (barras e blocos) — nenhum texto
 * de interface aqui; o rótulo "simulada" deixa claro que não é o vídeo real.
 */
export function StreamPreview({ window }: { window: RemoteWindow }) {
  const { t } = useTranslation();
  return (
    <div
      className="relative overflow-hidden bg-base"
      style={{ aspectRatio: `${window.bounds.width} / ${window.bounds.height}` }}
      aria-hidden="true"
    >
      {renderContent(window)}
      <span className="pointer-events-none absolute bottom-2 right-2 rounded-md border border-line bg-void/85 px-1.5 py-0.5 font-mono text-[9px] uppercase tracking-[0.08em] text-ink-muted">
        {t('streams.previewLabel')}
      </span>
    </div>
  );
}

function renderContent(window: RemoteWindow): ReactNode {
  switch (window.appKind) {
    case 'browser':
      return <BrowserMock />;
    case 'terminal':
      return <TerminalMock />;
    case 'editor':
      return <EditorMock />;
    case 'slides':
      return <SlidesMock />;
    case 'finder':
      return <FinderMock />;
    default:
      return <GenericMock />;
  }
}

/** Barra cinza de "linha de texto" dos wireframes. */
function Bar({ className }: { className: string }) {
  return <span className={`block rounded-full bg-ink/10 ${className}`} />;
}

function BrowserMock() {
  return (
    <div className="flex h-full flex-col">
      {/* barra do navegador */}
      <div className="flex h-7 shrink-0 items-center gap-1.5 border-b border-line bg-raised px-3 sm:h-8">
        <span className="size-1.5 rounded-full bg-line-strong" />
        <span className="size-1.5 rounded-full bg-line-strong" />
        <span className="size-1.5 rounded-full bg-line-strong" />
        <span className="mx-auto flex h-4 w-[46%] items-center justify-center rounded-full border border-line bg-inset font-mono text-[8px] text-ink-faint">
          hermes.local/artigo
        </span>
        <span className="w-6" />
      </div>
      {/* página */}
      <div className="flex flex-1 flex-col gap-2 p-4 sm:gap-2.5 sm:p-5">
        <span className="block h-1.5 w-10 rounded-full bg-hermes/70" />
        <span className="block h-2.5 w-3/4 rounded-full bg-ink/25" />
        <span className="block h-2.5 w-1/2 rounded-full bg-ink/25" />
        <div className="mt-1 flex flex-col gap-1.5">
          <Bar className="h-1.5 w-full" />
          <Bar className="h-1.5 w-[94%]" />
          <Bar className="h-1.5 w-[88%]" />
          <Bar className="h-1.5 w-[58%]" />
        </div>
        <div className="mt-auto flex h-[34%] items-center justify-between gap-3 rounded-lg border border-hermes/20 bg-hermes/[0.06] px-4">
          <div className="flex flex-1 flex-col gap-1.5">
            <span className="block h-1.5 w-12 rounded-full bg-ink/15" />
            <Bar className="h-1.5 w-full" />
            <Bar className="h-1.5 w-2/3" />
          </div>
          <HermesGlyph className="size-8 shrink-0 text-hermes-soft/60 sm:size-10" />
        </div>
      </div>
    </div>
  );
}

function TerminalMock() {
  return (
    <div className="flex h-full flex-col gap-1 overflow-hidden bg-inset p-3 font-mono text-[9.5px] leading-relaxed text-ink-soft sm:p-4 sm:text-[11px]">
      <div className="truncate">
        <span className="text-hermes-soft">~/hermes</span>
        <span className="text-ink-faint"> $ </span>
        swift build -c release
      </div>
      <div className="truncate">
        <span className="text-ink-faint">[10/12]</span> Compiling WindowRecorder.swift
      </div>
      <div className="truncate">
        <span className="text-ink-faint">[11/12]</span> Compiling MultiWindowProbe.swift
      </div>
      <div className="truncate">
        <span className="text-ink-faint">[12/12]</span> Linking hermes-spike0
      </div>
      <div className="truncate">
        <span className="text-ok">✓ Build complete</span>
        <span className="text-ink-faint"> (8.41s)</span>
      </div>
      <div>
        <span className="text-hermes-soft">~/hermes</span>
        <span className="text-ink-faint"> $ </span>
        <span className="ml-0.5 inline-block h-3 w-1.5 translate-y-0.5 bg-hermes animate-caret" />
      </div>
    </div>
  );
}

function EditorMock() {
  return (
    <div className="flex h-full justify-center bg-surface p-3 sm:p-5">
      <div className="flex h-full w-[88%] flex-col gap-2 rounded-md border border-line bg-raised p-3 shadow-[0_8px_24px_rgba(0,0,0,0.3)] sm:gap-2.5 sm:p-4">
        <span className="block h-2.5 w-1/2 rounded-full bg-ink/25" />
        <span className="block h-1.5 w-1/4 rounded-full bg-ink/10" />
        <span className="my-1 block h-px w-full bg-line" />
        <div className="flex flex-col gap-1.5">
          <Bar className="h-1.5 w-full" />
          <Bar className="h-1.5 w-[92%]" />
          <Bar className="h-1.5 w-[97%]" />
          <Bar className="h-1.5 w-[60%]" />
        </div>
        <div className="mt-1 flex flex-col gap-1.5">
          <span className="flex items-center gap-2">
            <span className="size-1.5 shrink-0 rounded-full bg-hermes/70" />
            <Bar className="h-1.5 flex-1" />
          </span>
          <span className="flex items-center gap-2">
            <span className="size-1.5 shrink-0 rounded-full bg-hermes/70" />
            <Bar className="h-1.5 w-3/4" />
          </span>
          <span className="flex items-center gap-2">
            <span className="size-1.5 shrink-0 rounded-full bg-hermes/70" />
            <Bar className="h-1.5 w-5/6" />
          </span>
        </div>
        <div className="mt-auto flex flex-col gap-1.5">
          <Bar className="h-1.5 w-full" />
          <Bar className="h-1.5 w-[86%]" />
        </div>
      </div>
    </div>
  );
}

function SlidesMock() {
  // Alturas das barras do gráfico (porcentagens) — uma destacada em carmim.
  const bars = [
    { height: '38%', accent: false },
    { height: '58%', accent: false },
    { height: '46%', accent: false },
    { height: '82%', accent: true },
    { height: '66%', accent: false },
  ];
  return (
    <div className="flex h-full flex-col gap-2 bg-[radial-gradient(ellipse_60%_50%_at_85%_0%,rgba(244,63,94,0.12),transparent_70%)] p-4 sm:gap-3 sm:p-5">
      <span className="block h-3 w-1/2 rounded-full bg-ink/25" />
      <span className="block h-3 w-1/3 rounded-full bg-ink/25" />
      <span className="block h-1 w-10 rounded-full bg-hermes" />
      <div className="mt-auto flex h-[42%] items-end gap-2 sm:gap-3">
        {bars.map((bar, index) => (
          <div key={index} className="flex h-full flex-1 flex-col items-center justify-end gap-1">
            <span
              className={`block w-full rounded-t-md ${bar.accent ? 'bg-hermes/75' : 'bg-line-strong'}`}
              style={{ height: bar.height }}
            />
            <span className="block h-1 w-2/3 rounded-full bg-ink/10" />
          </div>
        ))}
      </div>
    </div>
  );
}

function FinderMock() {
  return (
    <div className="flex h-full">
      <div className="flex w-[27%] flex-col gap-2 border-r border-line bg-raised p-2.5 sm:gap-2.5 sm:p-3">
        {[70, 55, 80, 45, 62].map((width, index) => (
          <span key={index} className="flex items-center gap-1.5">
            <span className="size-1.5 shrink-0 rounded-full bg-line-strong" />
            <span className="block h-1.5 flex-1 rounded-full bg-ink/10" style={{ maxWidth: `${width}%` }} />
          </span>
        ))}
      </div>
      <div className="flex flex-1 flex-col p-3">
        <span className="block h-2 w-1/3 rounded-full bg-ink/20" />
        <div className="mt-3 grid flex-1 grid-cols-3 gap-2">
          {Array.from({ length: 6 }, (_, index) => (
            <div
              key={index}
              className="flex flex-col items-center justify-center gap-1.5 rounded-lg border border-line bg-raised/60"
            >
              <Folder className="size-4 text-ink-faint sm:size-5" strokeWidth={1.5} />
              <span className="block h-1 w-2/3 rounded-full bg-ink/10" />
            </div>
          ))}
        </div>
      </div>
    </div>
  );
}

function GenericMock() {
  return (
    <div className="flex h-full flex-col gap-2 p-4">
      <Bar className="h-2.5 w-1/3" />
      <Bar className="h-1.5 w-full" />
      <Bar className="h-1.5 w-4/5" />
      <Bar className="mt-auto h-1.5 w-1/2" />
    </div>
  );
}
