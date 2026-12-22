# Design System — Hermes

> Sistema visual da casca Hermes (React + TailwindCSS + shadcn/ui), derivado da identidade
> do ecossistema THEROVERSE. Cada ferramenta tem sua zona espectral; o Hermes é o Carmim.

## Direction

**THESIS** — Hermes é o mensageiro entre dois mundos: a janela remota é um portal, não um
espelho de tela. A interface se comporta como um instrumento de precisão (console de
transmissão): densa onde há dados, silenciosa onde há conteúdo.

**Cena física** — pessoa em casa/escritório, ambiente controlado, olhando para um monitor
ou tela de celular por longos períodos enquanto o app real roda em outro aparelho. Luz
ambiente baixa a média → superfície cosmos escura, sem brilho decorativo, contraste alto
só onde importa.

**Em uma frase** — "Cosmos escuro do THEROVERSE com um fio carmim atravessando a interface:
o rastro do mensageiro."

## Color

Estratégia: **Restrained** — neutros tintados de azul-noite + um acento (Carmim Hermes),
mais cores semânticas contidas. O acento aparece como sinal, nunca como decoração espalhada.

### Zona espectral do Hermes (exclusiva — não usada por nenhuma outra ferramenta)

| Token | Valor | Uso |
|---|---|---|
| `--hermes-primary` | `#F43F5E` | ação primária, estado ativo, foco da marca |
| `--hermes-secondary` | `#BE123C` | pressed/hover escuro, gradientes de marca |
| `--hermes-accent` | `#FDA4AF` | texto sobre superfícies carmim, detalhes |
| `--hermes-glow` | `rgba(244, 63, 94, 0.35)` | halo de estado (conexão, transferência) |
| `--hermes-bg-dark` | `#220A12` | superfície tintada para blocos de marca |

### Neutros cosmos (herdados do THEROVERSE)

| Token | Valor | Uso |
|---|---|---|
| `--bg-void` | `#070B14` | fundo da aplicação |
| `--bg-base` | `#0B0F17` | fundo padrão |
| `--bg-surface` | `#090E1A` | cards e painéis |
| `--bg-raised` | `#0C1220` | modais, popovers, headers |
| `--bg-inset` | `#050811` | código, telemetria, previews |
| `--border-subtle` | `#1E293B` | divisores e bordas padrão |
| `--border-strong` | `#334155` | hover e foco de campos |
| `--text-primary` | `#F1F5F9` | títulos e texto principal |
| `--text-secondary` | `#CBD5E1` | corpo secundário |
| `--text-muted` | `#94A3B8` | rótulos, metadados |
| `--text-faint` | `#64748B` | placeholders, desabilitado (nunca para texto essencial) |

### Semânticas

| Token | Valor | Uso |
|---|---|---|
| `--success` | `#34D399` | online, transferência concluída |
| `--warning` | `#FBBF24` | permissão pendente, latência degradada |
| `--danger` | `#FB7185` | erro, recusa, ação destrutiva |
| `--info` | `#38BDF8` | dicas neutras |

Regras: carmim é ação/identidade; verde/âmbar/rosa-vermelho são estado. Nunca usar carmim
para erro (erro = `--danger`). Seleção de texto: carmim a 25% + texto `--hermes-accent`.

## Typography

| Papel | Fonte | Escala |
|---|---|---|
| Display / títulos | `Space Grotesk` | 28 / 22 / 18 px, tracking -0.02em |
| Interface / corpo | `Plus Jakarta Sans` | 15 base, 13 secundário, 12 rótulo |
| Dados / telemetria | `JetBrains Mono` | 12–13 px, `tabular-nums` sempre |

Mono só para o que é dado de verdade: FPS, latência, bitrate, progresso, atalhos, IDs.
Medida de texto corrido: 60–72ch. Rótulos em caixa alta só quando forem metadados de
sistema, com tracking 0.08em.

## Spacing, Radius, Elevation

- Grid base 4 px; ritmo de espaçamento 4 / 8 / 12 / 16 / 24 / 32 / 48.
- Raios: `8px` controles, `12px` cards, `16px` painéis, `999px` apenas em status/pills.
- Elevação: sombra com offset e blur suave (`0 8px 24px rgba(0,0,0,.35)`), nunca halo
  colorido de offset zero. Profundidade vem de camadas de superfície + borda de 1px.
- Sem barras coloridas laterais em cards; estado é indicado por ícone + rótulo + cor.

## Iconography

- Biblioteca: `lucide-react` (traço 1.75) para UI; ícones de marca e ilustrações de estado
  são SVG autorais.
- Grade 64×64, traço mestra 3–3,25 px, `stroke-linecap="round"`, `stroke-linejoin="round"`.
- Símbolo do Hermes: **moldura de janela + asa/arco de passagem** (o portal), em carmim
  sobre squircle escuro. Variantes: app tile, linha, glyph animado (abertura do portal).
- Sem emojis como ícone; sem glifos Unicode no lugar de SVG.

## Motion

- Gramática: **"atravessar"**. Elementos surgem de um lado e assentam com ease-out
  exponencial (`cubic-bezier(0.16, 1, 0.3, 1)`), 180–260 ms para UI; 400–600 ms só para
  a assinatura (abertura do portal, transferência).
- Momento assinado: a abertura de uma janela remota — o contorno da janela se desenha
  (stroke-dashoffset) e o conteúdo entra por máscara.
- Estados vivos: SVG animado para "procurando Mac", "conectando", "transferindo arquivo".
  Loops são lentos (≥ 2s) e param quando a aba perde foco.
- Hover/pressed: 120–150 ms, só cor/borda/deslocamento de 1–2 px.
- `prefers-reduced-motion: reduce` desliga loops e reduce transições a fade de 0 ms.
- Animações em CSS/WAAPI; sem bibliotecas pesadas de animação.

## Components (shadcn/ui como base, tokens próprios por cima)

Primitivos: `Button` (primary/secondary/ghost/danger), `IconButton`, `Input`, `Switch`,
`Tabs`, `Dialog`, `Sheet`, `Tooltip`, `Toast`, `Progress`, `Badge`, `Separator`,
`ScrollArea`, `Select`, `DropdownMenu`.

Compostos reutilizáveis:
- `StatusDot` — online/offline/degradado com rótulo (nunca só cor).
- `DeviceCard` — Mac/cliente: nome, plataforma, IP, estado, ação conectar.
- `WindowCard` — ícone do app, título, app, tamanho, estado (aberta/minimizada/focada).
- `StreamSurface` — moldura da janela transmitida + barra de telemetria opcional.
- `TransferCard` — arquivo, origem/destino, estado, progresso, ações aceitar/recusar.
- `EmptyState` — ícone/glyph animado + título + uma ação.
- `PermissionStep` — passo de permissão do macOS com estado e link para Ajustes.
- `LanguageSwitcher` — pt-BR / EN / ES.
- `Kbd` — atalhos.

Regras: um único componente por conceito; variações via props/`cva`; nenhuma tela
reimplementa botão/card. Todo texto visível vem de chave i18n.

## Layout

- Janela do cliente: barra lateral esquerda (dispositivos + navegação) 248 px; área
  principal com header de contexto; largura máxima de conteúdo 1120 px.
- Lista de janelas em grade responsiva de `WindowCard` (auto-fill, mín. 280 px).
- Janelas transmitidas são janelas nativas do SO (renderizadas pelo motor Moonlight) —
  a casca React cuida do plano de controle, catálogo, onboarding, clipboard, share e
  configurações.
- Breakpoints: 640 / 768 / 1024 / 1280. Em < 768 px a barra lateral vira sheet.
- Mobile (Fase 5): navegação inferior, alvos ≥ 44 px, folha de compartilhamento nativa.

## States

Toda tela define: carregando (skeleton com pulso contido), vazio (EmptyState com ação),
erro (o que aconteceu + como recuperar), sucesso, offline, permissão negada, texto longo
(pt-BR/en/es) e foco de teclado visível (anel carmim 2 px + offset 2 px).

## Copy

- pt-BR, inglês e espanhol. Voz direta, sem hype, sem exclamações.
- Botões nomeiam a ação ("Abrir janela", "Aceitar e baixar", "Recusar").
- Erros dizem o problema e a recuperação ("Sem permissão de gravação de tela. Abra
  Ajustes do Sistema → Privacidade e Segurança → Gravação de Tela e reative o Hermes.").
- Termos fixos: "Mac", "janela", "dispositivo", "compartilhar", "clipboard".
