# Spike 0 — Captura de janela isolada (macOS)

Utilitário **isolado** (não é fork, não faz streaming, não substitui Sunshine/Moonlight)
que respondeu com código rodando no Mac às perguntas que travavam o fork:

- **Risco A** — menus suspensos, popups, tooltips e diálogos aparecem quando capturamos
  uma janela isolada com `SCContentFilter(desktopIndependentWindow:)`?
- **Risco B** — o macOS consegue alimentar **duas ou mais** `SCStream`s de janelas
  diferentes ao mesmo tempo, cada uma com resolução/taxa próprias? (No protocolo, isso
  vira multiplexação — decisão registrada no ADR-005.)
- **Diálogos** — como mostrar modais do app e diálogos do sistema sem transmitir a tela
  inteira, e o que fazer quando o macOS está em Secure Input?

**Resultados reais, números e limitações:** [`docs/spike-0-results.md`](../../docs/spike-0-results.md).
**Decisões de arquitetura:** ADR-005, ADR-008, ADR-009 e ADR-010 em
[`docs/architecture.md`](../../docs/architecture.md).

APIs usadas (todas oficiais, macOS 13+): `CGWindowListCopyWindowInfo`, `SCShareableContent`,
`SCContentFilter(desktopIndependentWindow:)`, `SCContentFilter(display:excludingWindows:)`,
`SCStream`, `AVAssetWriter`, `AVAssetImageGenerator`, `IsSecureEventInputEnabled()`
(Carbon/HIToolbox).

O pacote tem dois executáveis:

- `hermes-spike0` — `list`, `record`, `multi`, `frames`, `dialogs`, `permissions`.
- `hermes-spike-target` — app controlado que abre 1 ou 2 janelas animadas e, via
  arquivo de gatilho, abre sozinho menu suspenso, sheet, `NSAlert` modal, popover,
  tooltip e menu de contexto. Também simula ocultação (`--hide-mode`) e sobreposição
  (`--layout overlap`).

## Pré-requisitos no Mac

- macOS 13 (Ventura) ou superior, **Xcode completo** (não só Command Line Tools).
- **Gravação de Tela** para o Terminal (ou iTerm) que roda o binário.
- Sessão gráfica **desbloqueada** (com a tela bloqueada o ScreenCaptureKit não entrega
  frames).
- **Acessibilidade** não é necessária para capturar/detectar via `CGWindowList`, mas é
  necessária para input sintético, resize por AX e refinamento de bounds de diálogos.
- Via SSH, processos **não herdam** o TCC do Terminal; dispare o `.command` com
  `open -a Terminal "$PWD/out/run-*.command"` (os scripts de `scripts/` são feitos para
  rodar no Terminal local).

## Build

```bash
cd spikes/spike0-window-capture
swift build -c release
BIN=.build/release/hermes-spike0
TARGET=.build/release/hermes-spike-target
```

## Testes automatizados (rodar no Terminal do Mac)

Todos gravam evidências em `out/` (ignorado pelo git):

| Script | O que valida | Saída |
|---|---|---|
| `bash scripts/risk-a.sh` | Risco A: menu, sheet, `NSAlert`, menu de contexto na captura isolada | `out/risk-a/` |
| `bash scripts/risk-a-popover.sh` | Popover e tooltip isolados (sem o modal antes) | `out/risk-a-popover/` |
| `bash scripts/risk-b.sh` | Risco B: baseline (1 janela) + 2 `SCStream`s simultâneas | `out/risk-b/` |
| `bash scripts/risk-hidden.sh [offscreen\|orderout\|miniaturize\|alpha0]` | Captura de janela escondida/fora da tela/minimizada | `out/risk-hidden/<modo>/` |
| `bash scripts/risk-occlusion.sh` | Janela coberta por outra do mesmo processo | `out/risk-occlusion/` |
| `bash scripts/risk-occlusion-cross.sh` | Janela coberta por janela de outro processo | `out/risk-occlusion-cross/` |
| `bash scripts/risk-dialog-app.sh [--force-display]` | Modal do app (`NSAlert`, L8) detectado e recortado | `out/risk-dialog-app/` (ou `risk-dialog-app-display/`) |
| `bash scripts/risk-dialog-system.sh` | Prompt de administrador (`SecurityAgent`) capturado pela janela | `out/risk-dialog-system/` |
| `bash scripts/risk-dialog-system-display.sh` | Mesmo prompt, forçando display + recorte no servidor | `out/risk-dialog-system-display/` |
| `bash scripts/risk-dialog-mixed.sh` | `NSAlert` + `SecurityAgent` ao mesmo tempo | `out/risk-dialog-mixed/` |

Os scripts de diálogo pedem a senha de administrador via
`osascript -e 'do shell script "true" with administrator privileges'` e **encerram o
prompt sem digitar senha** (kill do `osascript`/`SecurityAgent`) ao final.

## Subcomando `dialogs`

```bash
$BIN dialogs --seconds 14 --out-dir out/dialogs \
  [--pid <pid-do-app>] [--window <id-da-janela-principal>] \
  [--fps 30] [--system-owners <lista>] [--force-display] [--debug]
```

- **Detecção (CGWindowList):**
  - `system`: donos conhecidos de agentes do sistema (`SecurityAgent`, `AuthorizationHost`,
    `CoreAuthUI`, `UserNotificationCenter`, …); agentes de autenticação têm prioridade.
  - `app-modal`: mesmo PID da sessão, janela diferente da principal, `layer` 1..99
    (exclui janela normal L0 e menus L101), `alpha > 0.05`, mínimo 160×80 pt.
  - Até vários diálogos ao mesmo tempo, um `SCStream` por diálogo.
- **Captura:**
  - se a janela do diálogo estiver em `SCShareableContent`: captura direta da janela
    (`desktopIndependentWindow`, pixels nativos, alfa, encoder sem ver a tela);
  - senão (ou com `--force-display`): captura o display em pixels nativos e **recorta no
    servidor antes do encoder** (pixels pares, limitados ao display, display com maior
    interseção). O `.mov`/`.png` gravado contém só o recorte.
- **Saída:** `dialog-<kind>-<id>.mov` e `.png` (primeiro frame completo), `detections.log`
  (detecção, plano de captura, frames, dropped/skipped, mudanças de `secure-input=0/1`).
- **Secure Input:** `IsSecureEventInputEnabled()` é consultado no loop e registrado a cada
  mudança; o macOS liga o Secure Input enquanto o prompt de senha está aberto.

### Limitações conhecidas do `dialogs`

- Para `NSAlert`, os bounds do `CGWindowList` incluem margem de sombra; o fallback por
  display mostra fundo nos cantos (o modo janela tem alfa e não tem esse problema). O
  recorte por display deve ser refinado com `AXPosition`/`AXSize` (exige Acessibilidade).
- `onScreenOnly` esconde a janela do app durante o prompt do `SecurityAgent` (escudo);
  a captura do modal encerra e só reinicia se a janela reaparecer na lista.
- Painéis fora do processo (abrir/salvar) e tooltips não estão cobertos/validados.
- Input sintético em diálogo com Secure Input não foi validado (sem Acessibilidade);
  tratar como bloqueado (cliente somente leitura + aviso).
- `SCDisplay.width/height` pode vir em points; use `pointPixelScale × contentRect`.

## Resultados (resumo)

- **Risco A:** menus (L101), sheets, menu de contexto e popover **aparecem**; `NSAlert`
  separado (L8) e diálogos do sistema **não**; tooltip não observado.
- **Risco B:** 2 janelas simultâneas a ~28–29 fps cada (~57 fps agregados), 0 dropped.
- **Diálogos:** `NSAlert` e `SecurityAgent` capturados em pixels nativos (janela e
  display+crop); Secure Input detectado (0→1→0 durante o prompt de senha).
- **Ocultação:** janela coberta continua a ~29 fps; esconder da tela (fora, minimizar,
  orderOut, alpha 0) degrada ou quebra a captura → v1 mantém a janela visível no Mac.
- **Transporte:** uma sessão de controle por cliente com N fluxos de janela
  multiplexados (ADR-005).

Detalhes completos em [`docs/spike-0-results.md`](../../docs/spike-0-results.md).
