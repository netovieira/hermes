# Spike 0 — Resultados (Mac real)

> Executado em **2026-12-22** no MacBook do autor. Todos os números abaixo vieram de
> execuções reais; os artefatos brutos ficam em `spikes/spike0-window-capture/out/`
> (ignorado pelo git). Este documento fecha o Spike 0 e libera a Fase 1.

## Ambiente

- **Data:** 2026-12-22
- **macOS (`sw_vers`):** 27.2.1 (build 26B131), arm64 (Apple Silicon)
- **Xcode (`xcodebuild -version`):** 27.3 (build 27C47)
- **Swift:** 6.4.4 (swift-driver 1.168.6)
- **Tela:** MacBook integrada, 1800×1169 pt @ 2× = 3600×2338 px (sem monitor externo)
- **Execução:** Terminal local do Mac (scripts `.command` abertos via `open -a Terminal`
  a partir do SSH). Processos SSH **não herdam** o TCC de Gravação de Tela; o Terminal
  tem Gravação de Tela concedida, **Acessibilidade não** (`UI elements enabled: false`).
- **Build:** `swift build -c release` no Mac.

---

## Risco A — menus, popups e diálogos na captura isolada

Execução principal (`scripts/risk-a.sh`): janela **545** do `hermes-spike-target`
(631×422 pt = **1262×844 px** @2×), 18 s a 30 fps pedidos → **386 frames (21,3 fps
médios), 0 dropped, 67 skipped**; `.mov` com 17,57 s reais.

| Elemento | Apareceu no vídeo? | Janela no `CGWindowList` (id / layer / pid) | Observações |
|---|---|---|---|
| Texto/animação (baseline) | **Sim** | 545 / L0 / alvo | captura básica funciona; 0 dropped |
| Menu suspenso | **Sim** | 560 / L101 / mesmo pid | frame 2,59 s |
| Sheet (diálogo da janela) | **Sim** | 561 / L0 / mesmo pid | frame 5,69 s; é anexado à janela |
| Modal separado (`NSAlert`) | **Não** | 563 / L8 / mesmo pid | frame 8,90 s só mostra a janela por baixo; durante a fase modal o `.mov` tem um **buraco de ~4 s** (9,73→13,87 s, confirmado com `AVAssetReader`) |
| Menu de contexto | **Sim** | 581 / L101 / mesmo pid | frame 15,38 s |
| Popover | **Sim** | 688 / L0 / mesmo pid (execução isolada `risk-a-popover.sh`) | frame 2,70 s; 266 frames, 29,1 fps, 0 dropped, 1 skipped |
| Tooltip | **Não observado** | 699 / L103 / mesmo pid | a janela existia ~2,2 s após o hover por `CGWarpMouseCursorPosition`; os frames 3,51/4,51/5,81 s não mostram o tooltip. Pode ser limitação da captura isolada **ou** do hover sintético (warp sem evento real de mouse) — não validado com mouse real |

**Resposta do Risco A:** a captura isolada inclui os popups do **mesmo processo** que o
próprio AppKit desenha junto/conectados à janela (menus, menu de contexto, sheet,
popover), mas **não** inclui janelas separadas do app (`NSAlert` em L8) nem janelas de
**outros processos** (diálogos do sistema). Tooltip ficou como limitação conhecida.

**Decisão:** manter captura isolada como caminho principal e implementar um **watcher de
diálogos** que detecta janelas modais do app e do sistema e grava só o recorte do
diálogo (janela própria quando capturável; display inteiro + crop no servidor como
fallback). O detalhamento vira o **ADR-009** em `docs/architecture.md`. Capturar a
região da tela ou compor tudo foi descartado (mais custo e exposição de tela).

---

## Fallback de diálogos (implementado e validado)

Implementação: `spikes/spike0-window-capture/Sources/hermes-spike0/DialogWatcher.swift`
(subcomando `hermes-spike0 dialogs`). Scripts de teste: `risk-dialog-app.sh`,
`risk-dialog-app.sh --force-display`, `risk-dialog-system.sh`,
`risk-dialog-system-display.sh`, `risk-dialog-mixed.sh`.

### Detecção (CGWindowList)

- `system`: dono em lista conhecida (`SecurityAgent`, `AuthorizationHost`, `CoreAuthUI`,
  `UserNotificationCenter`, …) — prioridade máxima para agentes de autenticação.
- `app-modal`: mesmo PID da sessão, janela diferente da principal, `layer` 1..99
  (exclui janela normal L0 e menus L101), `alpha > 0.05`, tamanho mínimo 160×80 pt.
- Vários diálogos podem ficar ativos ao mesmo tempo (um `SCStream` por diálogo,
  coerente com o ADR-005).

### Captura

1. **Janela do diálogo** (preferido): se a janela aparece em `SCShareableContent`, usa
   `SCContentFilter(desktopIndependentWindow:)`. O encoder nunca vê o resto da tela e o
   PNG/stream tem alfa nas bordas/sombra.
2. **Fallback display + recorte no servidor** (`--force-display` força este caminho):
   um `SCStream` do display em pixels nativos (3600×2338), recorte no `CVPixelBuffer`
   antes do encoder — o cliente nunca recebe a tela inteira. Bounds pares, limitados ao
   display, display com maior interseção.

### Resultados

| Caso | Detecção | Modo | Recorte | Frames / fps médio | dropped / skipped | Secure Input | Evidência (em `out/`) |
|---|---|---|---|---|---|---|---|
| Modal do app (`NSAlert`) | `app-modal` janela 959, L8, bounds 661,136 478×448 | janela (contentRect 450×420 pt @2×) | 900×840 px | 1 / 0,2 (conteúdo estático; 116 idle) | 0 / 116 | 0 | `risk-dialog-app/dialog-app-modal-959.png` — alerta completo, PNG com transparência ao redor |
| Modal do app com fallback | `app-modal` janela 971, L8, bounds 703,175 394×370 | display → crop 1406,350 | 788×740 px | 128 / 28,8 | 0 / 2 | 0 | `risk-dialog-app-display/dialog-app-modal-971.png` — **inclui fundo ao redor do alerta**: bounds do `NSAlert` têm margem de sombra (~67 pt) |
| Senha de administrador (`SecurityAgent`) | `system` janela 916, L1000, 770,225 260×400 | janela | 520×800 px | 126 / 14,4 (8,7 s) | 0 / 3 | (execução anterior ao log de secure input) | `risk-dialog-system/dialog-system-916.png` — diálogo limpo em pixels nativos |
| Senha de administrador com fallback | `system` janela 945, L1000, 770,225 260×400 | display → crop 1540,450 | 520×800 px | 112 / 12,9 | 0 / 144 | **0 → 1 → 0** | `risk-dialog-system-display/dialog-system-945.png` — nítido, crop exato, sem fundo |
| Prompt TCC de automação (`UserNotificationCenter`) | `system` janela 933, L8, 695,145 438×390 | display → crop 1390,290 | 876×780 px | 136 / 10,7 | 0 / 231 | 0 | `risk-dialog-tcc/dialog-system-933.png` — outro prompt do sistema também é capturado (não há senha) |
| Misto: `NSAlert` + `SecurityAgent` | 1015 (`app-modal`, L8) + 1018 (`system`, L1000) | janela + janela | 856×804 e 520×800 px | 2 e 161 | 0 / 33 e 0 / 1 | 0 → 1 (15,775) → 0 (21,561) | `risk-dialog-mixed/` — ver limitação nº 3 |

### Secure Input

- `IsSecureEventInputEnabled()` (Carbon/HIToolbox) foi registrado a cada mudança:
  - 13:25:49.918 → `secure-input=1`; 13:25:49.920 → janela do `SecurityAgent` detectada;
    13:25:58.380 → `secure-input=0` quando o prompt fechou.
  - No teste misto: `1` às 15,775 s e `0` às 21,561 s.
- Ou seja: **o macOS liga Secure Input enquanto o diálogo de senha está na tela**. Com
  isso, eventos sintéticos de teclado são bloqueados pelo sistema.
- **Política do Hermes (a implementar no fork do Sunshine, Fase 1):** enquanto
  Secure Input estiver ligado, o cliente entra em **somente leitura** e mostra o aviso
  “ação necessária no Mac”; o servidor não encaminha teclado. A senha é digitada
  **localmente no Mac** — o Hermes não captura, não loga e não encaminha a senha.
- Não foi possível testar injeção sintética de input nos diálogos porque o Terminal está
  **sem Acessibilidade**; tratar como bloqueado até validar no Mac com a permissão.

### Limitações e pendências do fallback

1. **Margem de sombra no crop de display:** no `NSAlert`, os bounds do `CGWindowList`
   são maiores que o conteúdo visível; o crop por display mostra o fundo nos cantos.
   O modo janela (com alfa) não tem esse problema. Para o fallback por display, refinar
   o recorte com o frame do **Accessibility** (`AXPosition`/`AXSize`) ou máscara de
   opacidade — exige permissão de Acessibilidade (não concedida nos testes).
2. **Detecção heurística:** lista de donos de sistema e regras de layer validadas só no
   macOS 27.2.1. `Accessibility` (`AXModal`, `AXDialog`, `AXSecureTextField`) ainda não
   é usada (sem permissão). Painéis fora do processo, como o `OpenAndSavePanelService`
   (abrir/salvar), **não** foram testados nem estão na lista.
3. **Escudo do SecurityAgent:** durante o prompt de senha, a janela do `NSAlert` sumiu
   do `CGWindowList` com `.optionOnScreenOnly`; a captura do modal encerrou após ~0,2 s
   de sobreposição, embora o alerta só tenha fechado 2,7 s depois. O watcher volta a
   capturar se a janela reaparecer na lista, mas a Fase 1 deve manter diálogos já
   conhecidos até a janela deixar de existir (e tratar o escudo).
4. **Diálogos simultâneos:** o código suporta N capturas ativas, mas a sobreposição
   longa de dois diálogos não foi validada (ver item 3).
5. **Diálogo estático na captura por janela:** gera 1–2 frames completos e centenas de
   frames `idle` (`skipped`). O pipeline do Sunshine deve **manter o último frame
   completo**; o display stream, por outro lado, entrega frames contínuos.
6. **`SCDisplay.width/height`** retornou **points** (1800×1169), não pixels nativos, no
   macOS 27.2.1. A primeira versão do crop saiu em meia resolução; a correção usa
   `SCContentFilter.pointPixelScale` × `contentRect` (macOS 14+) = 3600×2338 e recorte
   em pixels nativos.
7. **Privacidade:** em produção, prompts do sistema devem ser **opt-in** e conservadores,
   sem persistir frames (só metadados), com buffers limpos; os PNGs/movies deste spike
   são evidência local em `out/` e não vão para o git.

---

## Risco B — múltiplas janelas simultâneas

- **Janelas:** `hermes-spike-target` 703 e 704, cada uma **1400×936 px** @2× (700×468 pt).
- **Linha de base (1 janela, 8 s, 30 fps pedidos):** 231 frames, **28,5 fps**, 0 dropped,
  4 skipped, 1400×936 px.
- **`multi` (2 janelas, 10 s, 30 fps pedidos por stream):**

| Janela | fps pedido | frames completos (recebidos) | fps medido | resolução | erros |
|---|---|---|---|---|---|
| 703 | 30 | 305 (314) | 28,34 | 1400×936 | nenhum |
| 704 | 30 | 304 (315) | 28,24 | 1400×936 | nenhum |

- **`aggregateFps`: 56,58** (609 frames completos em 10,76 s). Execução anterior
  (janelas 664/665) repetiu o resultado: 298/300 frames, 28,9/29,1 fps, agregado 58,1.
- Os PNGs de evidência mostram conteúdos distintos (faixa carmim × faixa azul-info)
  corretos em cada fluxo.

**Resposta do Risco B (captura):** **sim** — o macOS alimenta N `SCStream`s isoladas
por janela simultaneamente, cada uma no seu tamanho nativo e ~28–29 fps (agregado
≈ soma), sem frames perdidos. A captura não é o gargalo.

### Testes complementares de visibilidade e sobreposição

| Cenário | Resultado | Leitura |
|---|---|---|
| Janela **totalmente fora da tela** (`x=-1200`) | 117 frames em 9 s (12,7 fps médios): ~30 fps até esconder, depois **~1 fps** (frames 4,40/5,40 s idênticos, 6,40 s diferente); 0 dropped, 1 skipped; `occlusionState` reportou visível | captura continua viva, mas **throttled**; inviável para tempo real; `occlusionState` não é confiável |
| Janela **parcialmente fora** (40 px visíveis) | 29,2 fps, 0 dropped, conteúdo animando | captura funciona, mas deixa faixa visível na tela do Mac (fallback visualmente ruim) |
| `miniaturize` | 111 frames (11,6 fps médios), mas para em ~3,8 s e congela | stream corta; não usar |
| `orderOut` | `SCStream` para com erro **-3808**; `record` retorna rc=1 | captura falha; não usar |
| `alphaValue = 0` | 107 frames (11,6 fps médios), 136 skipped; depois de esconder os frames ficam **pretos** | inútil para ocultar |
| Tela bloqueada | 0 frames | captura exige sessão desbloqueada |
| **Janela coberta** (mesmo processo: 826/827, 700×468 pt) | 297/300 frames, 28,68/28,97 fps, agregado 57,65; tick 348 nas duas | captura isolada funciona mesmo coberta |
| **Janela coberta** (cross-process: 841 atrás de 846, 1400×936) | 309/306 frames, 29,10/28,82 fps, agregado 57,92; ticks independentes 399/376; `screen.png` mostra só a de cima | cobertura não atrapalha; o fluxo de baixo continua íntegro e isolado |

**Conclusão de visibilidade:** não dá para “esconder” a janela da tela física do Mac
com APIs públicas e continuar transmitindo em tempo real. Sobreposição/cobertura é o
caso normal e funciona. Sessões gráficas separadas não existem no macOS (um único
WindowServer); Spaces não ajudam; `CGVirtualDisplay` é API privada e não foi testada.
**Decisão (ADR-010):** v1 mantém a janela visível no Mac (pode ficar coberta por
outras); modo “headless”/display virtual fica adiado e marcado como experimental.

---

## Análise no código do Sunshine (protocolo) e decisão de transporte

- **O Sunshine aceita mais de uma sessão simultânea?** O RTSP mantém **um único slot de
  sessão pendente** (`launch_event`, `src/rtsp.cpp:590-598`, “single pending RTSP
  session”). Várias sessões RTSP concorrentes disputariam esse slot, além de multiplicar
  pareamento, portas, cifra e canais de controle. O pipeline de captura/encoder do
  Sunshine é montado por display (`SCCapture` initWithDisplay, `display.mm`) e o control
  stream já é indexado por tipo (`IDX_INPUT_DATA=5`, `src/stream.cpp:39-54`).
- **Multiplexação de fluxos sobre uma conexão é viável?** Sim: o control stream é
  indexado e cada fluxo de vídeo pode carregar `windowId`; as mensagens novas do Hermes
  entram como novos tipos nesse canal (ADR-004). O trabalho extra é no protocolo/framing
  e no `moonlight-common-c`, não na captura.
- **Decisão:** **uma sessão de controle/transporte por cliente↔Mac, com N fluxos de
  janela independentes multiplexados**. Cada janela continua com captura própria
  (`SCStream`), encoder próprio, orçamento de fps/bitrate/resolução próprio, roteamento
  de input próprio (`windowId`), estado e telemetria próprios — multiplexar é só
  transporte, nunca display compartilhado (reafirma o ADR-005). Registrar também:
  captura de N janelas é viável (acima); a decisão será validada ponta a ponta na
  Fase 1 com 1 janela e depois com 2.

---

## Conclusão para sair do Spike 0

- [x] Risco A respondido com vídeo gerado
- [x] Risco B respondido com números de `summary.json`
- [x] Decisão de arquitetura registrada em `docs/architecture.md` (ADR-005,
      ADR-008, ADR-009, ADR-010)
- [x] Fallback de diálogos implementado e validado no Mac (app, sistema, Secure Input)
- [x] Próximo passo definido: **Fase 1 — fork do Sunshine compilando no Mac + 1 janela
      no cliente Ubuntu** (`plano-hermes.md`)

### Itens que dependem de ação manual no Mac (não bloqueiam a Fase 1 de código)

- `sudo bash ~/hermes/scripts/mac/install-keep-awake.sh` para instalar o LaunchDaemon
  que mantém o Mac acordado com a tampa fechada na AC.
- Conceder **Acessibilidade** ao Terminal (ou ao futuro Hermes/Sunshine) para validar
  input sintético, resize por AX e refinamento de bounds de diálogos.
- Validar com mouse/teclado reais o tooltip da captura isolada e o input em diálogo
  com Secure Input (hoje tratado como bloqueado).
