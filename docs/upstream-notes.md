# Notas dos upstreams — Sunshine e Moonlight

Leitura inicial dos forks bases feita em **2026-12-22** a partir de clones rasos em
`/projects/upstreams/`. Serve para orientar a Fase 1 (fork do Sunshine) e a Fase 2 (fork
do Moonlight) sem reinventar nada: tudo abaixo é código que já existe no upstream e que
será **estendido por patch cirúrgico**, não substituído (ADR-001 e ADR-002).

| Upstream | Commit analisado | Data do commit |
|---|---|---|
| `LizardByte/Sunshine` | `93cf1bca8637a174084aaa37c15d9f86b8722a66` | 2026-12-21 |
| `moonlight-stream/moonlight-qt` | `14fddddf941c897bfb0e54e1449406da93e1a85b` | 2026-12-21 |

> Os números de linha abaixo são desse recorte; ao rebasear o fork, reconfira pelo símbolo
> (nome de função/constante), não pela linha.

## Sunshine (servidor macOS)

### Captura no macOS — ScreenCaptureKit já está lá, mas só para display inteiro

- Arquivos: `src/platform/macos/sc_capture.{h,mm}`, `sc_capture_loop.{h,cpp}`,
  `display.mm`, `vt_encoder.mm` (encoder VideoToolbox).
- O objeto `SCCapture` é criado por display: `initWithDisplay:frameRate:`
  (`sc_capture.h:143`, chamado em `display.mm:637`).
- O filtro de conteúdo é sempre montado a partir do display:
  `newContentFilterWithDisplay:excludingWindows:` (`sc_capture.mm:233`), que exclui apenas
  as janelas do indicador de privacidade (`privacyIndicatorWindows`, `sc_capture.mm:51`).
- O stream é um `SCStream` com `SCContentFilter` + `SCStreamConfiguration`
  (`sc_capture.mm:282-284`), `captureResolution = SCCaptureResolutionBest`
  (`sc_capture.mm:342`) e `minimumFrameInterval = CMTimeMake(9, fps * 10)`
  (`sc_capture.mm:354`).
- **O que falta para o Hermes**: filtrar por janela. O ScreenCaptureKit oferece
  `SCContentFilter initWithDesktopIndependentWindow:` (macOS 13+) — é o mesmo caminho que
  o Spike 0 exercita em `spikes/spike0-window-capture/WindowRecorder.swift` — ou
  `initWithDisplay:includingWindows:`. A troca é localizada no filtro; o resto do pipeline
  (loop de captura, encoder VT, RTSP) permanece.
- Decisão de design a validar no Mac: manter `pixelFormat`/resolução do Spike 0 alinhados
  aos do Sunshine (`sc_capture.mm:330-390`) para não introduzir conversão extra.

### RTSP — um único slot de sessão pendente

- `src/rtsp.cpp` mantém `safe::event_t launch_event` (linha 612) e só aceita **uma** sessão
  pendente: o comentário em `src/rtsp.cpp:590` diz literalmente
  *"We currently only support a single pending RTSP session"*, e o `launch_event.pop()`
  aparece em `src/rtsp.cpp:598`.
- Implicação provável (a confirmar com o Spike 0 + prova de conceito): **N sessões RTSP
  independentes** disputariam esse slot. O caminho mais natural para múltiplas janelas é
  **uma sessão de controle com N fluxos multiplexados**, ou estender o slot para uma fila
  indexada por `windowId`. A decisão fica registrada em `docs/architecture.md` (ADR-005)
  depois dos números do Spike 0.
- **Decisão (Spike 0, 2026-12-22):** **uma sessão de controle/transporte por cliente
  com N fluxos de janela independentes multiplexados** (ver ADR-005 e
  `docs/spike-0-results.md`). Captura: 2 `SCStream`s por janela a ~28–29 fps cada,
  agregado ~57 fps, 0 dropped. N sessões RTSP separadas foram descartadas pelo slot
  único.

### Protocolo — control stream indexado

- `src/stream.cpp:39-54` define os tipos do control stream:
  `IDX_START_A=0`, `IDX_START_B=1`, `IDX_INVALIDATE_REF_FRAMES=2`, `IDX_LOSS_STATS=3`,
  `IDX_INPUT_DATA=5`, `IDX_RUMBLE_DATA=6`, `IDX_TERMINATION=7`, `IDX_PERIODIC_PING=8`,
  `IDX_REQUEST_IDR_FRAME=9`, `IDX_ENCRYPTED=10`, `IDX_HDR_MODE=11` … até `IDX_SET_PLAYER_LEDS=16`.
- A entrada chega como mensagens `IDX_INPUT_DATA`, tratadas em `src/stream.cpp:1259`, e são
  repassadas ao input do sistema (`src/platform/macos/input.cpp`).
- **O que falta para o Hermes**: mensagens novas de controle (catálogo de janelas, foco,
  minimizar/restaurar/fechar, clipboard, oferta/aceite/recusa/progresso de arquivo,
  vínculo fluxo↔janela). Elas entram como novos tipos no control stream — o mesmo canal de
  `IDX_INPUT_DATA`, com o cuidado de `IDX_ENCRYPTED` (`stream.cpp:750/1342`) — e precisam
  existir também no `moonlight-common-c` forkado. É exatamente o que o ADR-004 prevê: um
  schema/IDL único no repo Hermes, com bindings para C++ e TypeScript.

## Moonlight-qt (cliente desktop)

- É um app **Qt Quick**: `app/main.cpp` registra `ComputerModel`/`AppModel`
  (`app/main.cpp:985-986`) e carrega `qrc:/gui/main.qml` (`app/main.cpp:1093`). As telas
  ficam em `app/gui/*.qml` (`AppView`, `PcView`, `SettingsView`, `StreamSegue`…).
- O motor fica separado da UI em `app/streaming/`:
  - `session.{h,cpp}`: `Session::initialize(QQuickWindow*)` (`session.cpp:620`),
    `startConnectionAsync()` (`session.cpp:1668`) chamando `LiStartConnection`
    (`session.cpp:1795`) com callbacks `cl*` (conexão, status, rumble, HDR…);
  - `video/`: decode via FFmpeg e renderizadores em `ffmpeg-renderers/`;
  - `input/`: `mouse.cpp`, `keyboard.cpp`, `gamepad.cpp`, `abstouch.cpp`, `reltouch.cpp`,
    todos enviando via `LiSend*` do `moonlight-common-c`;
  - `audio/`: renderizadores de áudio.
- **Submódulos não inicializados** no clone atual:
  `moonlight-common-c/moonlight-common-c`, `qmdnsengine/qmdnsengine`,
  `app/SDL_GameControllerDB`. Antes de mexer no protocolo:
  `git submodule update --init --depth 1`.
- **O que interessa ao Hermes**: o motor (sessão, decode, render, input) fica intacto; a
  UI QML é a candidata natural a ser trocada pela casca React (o fork aponta o carregador
  para o WebView/bridge, decisão de Fase 1/2). Como o `Session` já recebe um
  `QQuickWindow*` e o app é Qt, a ponte mais curta tende a ser **Qt WebEngine +
  QWebChannel** expondo um objeto de controle à casca; a alternativa (sidecar + IPC)
  depende de medir o peso de empacotar o WebEngine no `.deb`/`.rpm`/`.exe`. Registrar a
  escolha com evidência no ADR-002.

## O que ainda precisa ser confirmado (no Mac ou no fork)

1. Comportamento real de duas sessões RTSP concorrentes no Sunshine (a decisão já foi
   por multiplexação; validar o pipeline multiplexado ponta a ponta na Fase 1).
2. Custo de codificar N janelas simultâneas com VideoToolbox (`vt_encoder.mm`) e o ganho
   do encoder compartilhado vs. um por janela.
3. Disponibilidade/peso de `Qt WebEngine` nos alvos de empacotamento do `moonlight-qt`.
4. Como o `moonlight-common-c` expõe os tipos de controle customizados usados pelos
   clientes móveis (Fase 5) — se dá para adicionar mensagens sem quebrar clientes antigos.

## Build do fork local (Hermes) — subpasso 1 da Fase 1

- Clone local: `/Users/anthero/hermes-forks/Sunshine`
- Branch: `hermes/fase1-subpasso1-build` (commit base `63ef8c9f4`, sem alterações no fonte)
- Commit base registrado: `63ef8c9f4 feat(web-ui): list detected displays in the Display Id menu (#6294)`
- Python usado na configuração do CMake: `3.12.16` (`/opt/homebrew/bin/python3.12`, via `brew install python@3.12`). Dependência de build apenas, não entra no produto final.
- Configuração: `cmake -G Ninja -DCMAKE_BUILD_TYPE=Release -DPython_EXECUTABLE=/opt/homebrew/bin/python3.12 ..`
- Build: `ninja` — 182/182 passos, `Sunshine.app/Contents/MacOS/Sunshine` (Mach-O arm64, ~29 MB) e `tests/test_sunshine` gerados sem erros. Nenhuma modificação aplicada ao fonte.

### Patch cirúrgico — captura por janela (SCContentFilter initWithDesktopIndependentWindow:)

- Arquivos alterados: `src/platform/macos/sc_capture.h` e `src/platform/macos/sc_capture.mm`.
- Mudança aditiva: o caminho de display existente (`initWithDisplay:` / `newContentFilterWithDisplay:`) permanece intacto.
- Novo inicializador `-initWithWindow:frameRate:` (macOS 13+): monta `SCContentFilter` via `initWithDesktopIndependentWindow:` para capturar **apenas** a janela escolhida, sem expor o resto da tela.
- Novo método de classe `+windowNames`: enumera janelas capturáveis do `SCShareableContent` (id, title, bundleIdentifier, ownerName, bounds) para o catálogo de aplicativos do Hermes.
- `captureVideoWithCursor:` seleciona o filtro de janela quando `isWindowCapture` está ativo, senão usa o filtro de display original.
- Build com o patch: `ninja` — compila `Sunshine.app` e `tests/test_sunshine` sem erros (Mach-O arm64, ~29 MB). Nenhuma regressão no caminho de display.

