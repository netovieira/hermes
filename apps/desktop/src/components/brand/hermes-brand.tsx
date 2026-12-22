import type { CSSProperties } from 'react';
import { cn } from '@/lib/utils';

/**
 * Marca do Hermes — identidade THEROVERSE.
 * Grade 64×64, traço 3,25 px, terminais arredondados, tile squircle.
 * Símbolo: uma janela com asa de mensageiro (o portal entre dois mundos).
 */

const GLYPH_STROKE = {
  fill: 'none',
  stroke: 'currentColor',
  strokeWidth: 3.25,
  strokeLinecap: 'round',
  strokeLinejoin: 'round',
} as const;

/** Glifo puro (herda a cor do texto). */
export function HermesGlyph({ className }: { className?: string }) {
  return (
    <svg viewBox="0 0 64 64" aria-hidden="true" className={className} {...GLYPH_STROKE}>
      {/* moldura da janela */}
      <rect x="10" y="20" width="32" height="26" rx="5.5" />
      {/* barra de título */}
      <path d="M10 28.5h32" />
      {/* asa / rastro do mensageiro saindo pela lateral */}
      <path d="M42.5 23.5c4.6-6.4 9.4-9.6 13.5-10.5" />
      <path d="M42.5 30.5c5-4.4 9.4-6.4 13.5-6.6" />
      <path d="M42.5 37.5c4.2-2.7 8-3.8 11.5-4" />
    </svg>
  );
}

const MARK_SIZES = {
  sm: 'size-8 rounded-[28%]',
  md: 'size-9 rounded-[28%]',
  lg: 'size-12 rounded-[28%]',
} as const;

/** Tile da marca: squircle escuro tintado de carmim + glifo. */
export function HermesMark({
  size = 'md',
  className,
}: {
  size?: keyof typeof MARK_SIZES;
  className?: string;
}) {
  return (
    <span
      className={cn(
        'grid shrink-0 place-items-center border border-hermes/30 bg-hermes-night text-hermes shadow-[inset_0_1px_0_rgba(255,255,255,0.07)]',
        MARK_SIZES[size],
        className,
      )}
    >
      <HermesGlyph className="size-[64%]" />
    </span>
  );
}

/** Wordmark: marca + nome + assinatura do ecossistema. */
export function HermesWordmark({ className }: { className?: string }) {
  return (
    <div className={cn('flex items-center gap-3', className)}>
      <HermesMark />
      <div className="min-w-0">
        <div className="font-display text-[17px] font-bold leading-none tracking-tight text-ink">
          Hermes
        </div>
        <div className="label-mono mt-1.5 text-[10px] leading-none">THEROVERSE</div>
      </div>
    </div>
  );
}

const spinStyle = (cx: number, cy: number): CSSProperties => ({
  transformOrigin: `${cx}px ${cy}px`,
});

/** Estado vazio de "Em execução": janela com portal pulsando. */
export function PortalIllustration({ className }: { className?: string }) {
  return (
    <svg viewBox="0 0 220 140" fill="none" aria-hidden="true" className={className}>
      <defs>
        <clipPath id="hermes-portal-clip">
          <rect x="47" y="43" width="126" height="70" rx="8" />
        </clipPath>
        <linearGradient id="hermes-beam" x1="0" y1="0" x2="0" y2="1">
          <stop offset="0" stopColor="var(--color-hermes)" stopOpacity="0" />
          <stop offset="0.5" stopColor="var(--color-hermes)" stopOpacity="0.35" />
          <stop offset="1" stopColor="var(--color-hermes)" stopOpacity="0" />
        </linearGradient>
      </defs>

      {/* moldura da janela */}
      <rect x="46" y="22" width="128" height="92" rx="12" className="stroke-line-strong" strokeWidth="2" />
      <path d="M46 42h128" className="stroke-line" strokeWidth="2" />
      <circle cx="60" cy="32" r="2.5" className="fill-line-strong" />
      <circle cx="70" cy="32" r="2.5" className="fill-line-strong" />
      <circle cx="80" cy="32" r="2.5" className="fill-line-strong" />

      {/* varredura de luz dentro da janela */}
      <g clipPath="url(#hermes-portal-clip)">
        <rect x="48" y="60" width="124" height="28" fill="url(#hermes-beam)" className="animate-portal-sweep" />
      </g>

      {/* portal: anéis concêntricos */}
      <circle cx="110" cy="78" r="32" className="stroke-hermes" strokeOpacity="0.14" strokeWidth="2" />
      <circle
        cx="110"
        cy="78"
        r="21"
        className="animate-spin-slow stroke-hermes"
        strokeOpacity="0.55"
        strokeWidth="2"
        strokeDasharray="7 7"
        style={spinStyle(110, 78)}
      />
      <circle cx="110" cy="78" r="9" className="stroke-hermes" strokeWidth="2.5" />
      <circle cx="110" cy="78" r="2.5" className="fill-hermes" />

      {/* asa do mensageiro atravessando a janela */}
      <path
        d="M132 66c6-9 14-14 26-15"
        className="stroke-hermes-soft"
        strokeWidth="2.5"
        strokeLinecap="round"
      />
      <path
        d="M134 74c6-5 12-8 19-9"
        className="stroke-hermes/50"
        strokeWidth="2.5"
        strokeLinecap="round"
      />

      {/* sinais de atividade */}
      <circle cx="186" cy="98" r="2.5" className="fill-ok" />
      <circle cx="186" cy="98" r="2.5" className="animate-signal stroke-ok" strokeWidth="1.5" />
      <circle cx="30" cy="58" r="2" className="fill-line-strong" />
    </svg>
  );
}

/** Estado de busca: radar varrendo a rede local. */
export function ScanIllustration({ className }: { className?: string }) {
  return (
    <svg viewBox="0 0 220 140" fill="none" aria-hidden="true" className={className}>
      <circle cx="110" cy="70" r="46" className="stroke-line" strokeWidth="2" />
      <circle cx="110" cy="70" r="29" className="stroke-line" strokeWidth="2" />
      <circle cx="110" cy="70" r="12" className="stroke-line-strong" strokeWidth="2" />

      {/* setor de varredura girando */}
      <g
        className="animate-spin-slow"
        style={{ transformOrigin: '110px 70px', transformBox: 'view-box' as CSSProperties['transformBox'] }}
      >
        <path d="M110 70 L110 24 A46 46 0 0 1 142 34 Z" className="fill-hermes/15 stroke-hermes/40" strokeWidth="1.5" />
      </g>

      <circle cx="110" cy="70" r="3.5" className="stroke-hermes" strokeWidth="2.5" />
      {/* Mac encontrado piscando */}
      <circle cx="143" cy="58" r="3.5" className="fill-ok" />
      <circle cx="143" cy="58" r="3.5" className="animate-signal stroke-ok" strokeWidth="1.5" />
      <circle cx="82" cy="92" r="2" className="fill-line-strong" />
      <circle cx="152" cy="96" r="2" className="fill-line-strong" />
    </svg>
  );
}

/** Transferência: duas janelas ligadas por um fluxo tracejado em movimento. */
export function TransferIllustration({
  className,
  quiet = false,
}: {
  className?: string;
  quiet?: boolean;
}) {
  return (
    <svg viewBox="0 0 220 120" fill="none" aria-hidden="true" className={className}>
      {/* janela de origem */}
      <rect x="12" y="30" width="56" height="44" rx="9" className="stroke-line-strong" strokeWidth="2" />
      <path d="M12 42h56" className="stroke-line" strokeWidth="2" />
      <circle cx="21" cy="36" r="1.8" className="fill-line-strong" />
      <path d="M24 55h30" className="stroke-line" strokeWidth="2" strokeLinecap="round" />
      <path d="M24 63h18" className="stroke-line" strokeWidth="2" strokeLinecap="round" />

      {/* janela de destino */}
      <rect x="152" y="46" width="56" height="44" rx="9" className="stroke-line-strong" strokeWidth="2" />
      <path d="M152 58h56" className="stroke-line" strokeWidth="2" />
      <circle cx="161" cy="52" r="1.8" className="fill-line-strong" />
      <path d="M164 71h30" className="stroke-line" strokeWidth="2" strokeLinecap="round" />
      <path d="M164 79h18" className="stroke-line" strokeWidth="2" strokeLinecap="round" />

      {/* fluxo entre as duas */}
      <path
        d="M68 52C92 52 108 68 152 68"
        className={cn('stroke-hermes', quiet ? 'opacity-30' : 'animate-dash-flow')}
        strokeWidth="2.5"
        strokeLinecap="round"
        strokeDasharray="6 7"
      />
      <path
        d="M143 61l9 7-10 5"
        className={cn('stroke-hermes', quiet && 'opacity-30')}
        strokeWidth="2.5"
        strokeLinecap="round"
        strokeLinejoin="round"
      />

      {/* pacote no meio do caminho */}
      <g className={cn(!quiet && 'animate-fade-up')}>
        <rect x="94" y="42" width="32" height="22" rx="6" className="fill-raised stroke-hermes/50" strokeWidth="1.75" />
        <path d="M103 50h14M103 56h9" className="stroke-hermes-soft" strokeWidth="2" strokeLinecap="round" />
      </g>
    </svg>
  );
}
