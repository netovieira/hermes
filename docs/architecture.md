# Arquitetura do Hermes

Documento vivo. Toda decisão aqui deriva de `plano-hermes.md` + instruções do autor do
projeto (DDD no código novo, comentários em pt-BR, identificadores em inglês, UI React
multi-idioma, motores forkados por baixo).

## Decisões (ADRs resumidos)

### ADR-001 — Motores forkados, Hermes como casca

- **Servidor**: fork do **Sunshine** (C++), com patches cirúrgicos para capturar janela
  isolada (ScreenCaptureKit), rotear entrada por janela e estender o protocolo.
- **Clientes**: fork do **Moonlight** (`moonlight-qt` no desktop; `moonlight-android` e
  `moonlight-ios` na Fase 5) + `moonlight-common-c` como biblioteca de protocolo.
- **Hermes** (este repo) é dono do que é novo: Spike 0, protocolo estendido como fonte
  única de verdade, contextos de domínio novos, casca React/Tailwind/shadcn, i18n,
  scripts de build/empacotamento e documentação.
- Licença: **GPLv3** em todo o projeto (compatível com Sunshine/Moonlight).

### ADR-002 — Motor como pacote, não como código importado

- O motor é consumido como **artefato de build + fronteira de processo/ponte** (sidecar
  ou bridge nativa), nunca reimplementado e nunca com C++ importado direto na UI.
- Pela fronteira passa só o **plano de controle**: descoberta, pareamento, catálogo de
  janelas, foco/minimizar/fechar, clipboard, transferências, configurações.
- **Vídeo, decode, render e captura de input ficam no motor nativo** (latência).
- No servidor Sunshine a fronteira é natural (já é daemon com API). No cliente, a ponte
  exata (Qt WebEngine dentro do fork × bridge nativa) é decidida com evidência na Fase 1/2.
- Se um componente do upstream se mostrar inadequado, troca-se só ele (estrangulamento),
  nunca o motor inteiro.

### ADR-003 — DDD no código novo do Hermes

DDD se aplica aos **contextos delimitados que o Hermes cria**. O código do upstream
continua no estilo do upstream; nossos patches nele são adaptadores finos.

| Contexto | Responsabilidade | Agregado / VOs principais |
|---|---|---|
| **Device Discovery** | Macs e clientes visíveis na rede, presença, capacidades | `Device`, `DeviceEndpoint`, `DeviceCapabilities` |
| **Session** | Conexão de controle + sessões de janela independentes (uma por janela transmitida), estados (idle→connecting→streaming→degraded→closed) | `Session`, `WindowSession` |
| **Window** | Catálogo e estado das janelas remotas; sincronização de título, bounds, foco, minimizar/restaurar | `RemoteWindow`, `WindowBounds`, mapeamento de coordenadas (Retina) |
| **Clipboard** | Política (ligado/desligado, texto/imagem), proteção contra loop de eco | `ClipboardPolicy`, `ClipboardEntry`, `LoopGuard` |
| **Transfer** | Compartilhar com Hermes: oferta → aceite/recusa → progresso → conclusão | `FileTransfer` (máquina de estados) |
| **App Catalog** | Apps instalados no Mac (inclui Finder e Lixeira) e atalhos `.desktop` no menu do Linux | `InstalledApp`, `LauncherShortcut` |
| **Input Routing** | Traduzir mouse/teclado/toque do cliente para a janela e coordenadas corretas | value objects + `CoordinateMapper` |

Regras: agregados publicam eventos; casos de uso orquestram; portas (interfaces) isolam
infraestrutura; nada de framework dentro do domínio. Os contextos são implementados
quando a fase correspondente chega (Window na Fase 1/2, Clipboard na 3, Transfer na 4).

### ADR-004 — Protocolo: uma fonte de verdade

- Reaproveitar o protocolo Sunshine/Moonlight onde der; estender com mensagens novas:
  lista de janelas (id, título, app, tamanho), janela aberta/fechada, minimizada/restaurada,
  título/tamanho/foco alterados, pedidos para abrir/fechar/minimizar, clipboard (texto/imagem),
  arquivo (oferta, aceite, recusa, progresso, conclusão).
- Cada fluxo de vídeo carrega o `windowId` ao qual pertence.
- A definição das mensagens novas vive em **um único schema/IDL** no repo Hermes, com
  geração de bindings para C++ (servidor/clientes) e TypeScript (casca). Sem duplicar
  estrutura de mensagem em cada linguagem.
- Handshake negocia versão do protocolo e capacidades (`multi-window`, `clipboard-text`,
  `clipboard-image`, `file-transfer`, `touch-input`, `window-controls`).

### ADR-005 — Múltiplas janelas: sessão independente por janela

**Requisito de produto (não negociável):** cada janela remota aberta no cliente é uma
**sessão independente de janela** — não é espelho de tela nem recorte de um fluxo único.

- Cada janela tem **captura própria** (um `SCStream` por janela), **encode próprio**,
  **orçamento próprio de fps/bitrate/resolução**, **roteamento de input próprio** (todo
  evento carrega o `windowId`), **estado de janela próprio** (foco, minimizar, restaurar,
  fechar, título, bounds) e **telemetria própria**.
- Abrir, minimizar, fechar ou ocupar uma janela no cliente **não pausa, não rouba foco e
  não divide o fluxo de vídeo** com as outras. No cliente, cada uma aparece como janela
  nativa separada, com sua própria sessão de vídeo/entrada.
- O que o upstream tem hoje: o Sunshine/Moonlight original foi feito para **uma sessão de
  display**. Por isso a Fase 1/2 estende o protocolo para N fluxos identificados por
  `windowId` e o cliente abre N janelas nativas, cada uma assinando só o seu fluxo.

**Decisão de transporte (fechada pelo Spike 0 em 2026-12-22):**

- **Uma sessão de controle/transporte por cliente↔Mac, com N fluxos de janela
  independentes multiplexados.** Cada janela mantém captura própria (`SCStream`),
  encoder próprio, orçamento próprio de fps/bitrate/resolução, roteamento de input
  próprio (`windowId`), estado e telemetria próprios.
- **Multiplexar é detalhe de transporte, nunca de produto:** cada fluxo dentro da
  sessão continua sendo uma sessão de janela isolada. Isso **não** pode virar um fluxo
  de display compartilhado entre janelas.
- Evidência (ver [`spike-0-results.md`](spike-0-results.md)):
  - captura: 2 `SCStream`s simultâneas por janela entregam ~28–29 fps cada (~57 fps
    agregados), 0 dropped; janela coberta continua a ~29 fps e isolada;
  - Sunshine: o RTSP aceita **um único slot de sessão pendente** (`launch_event`,
    `src/rtsp.cpp:590-598`), o que torna N sessões RTSP separadas caras e disputadas;
    o control stream já é indexado por tipo (`IDX_INPUT_DATA=5` etc.,
    `src/stream.cpp:39-54`) e é o canal natural para as mensagens novas (ADR-004).
- N sessões de transporte separadas foi descartado (slot único de RTSP, pareamento/cifra
  repetidos por janela); a decisão será validada ponta a ponta na Fase 1 (1 janela e
  depois 2 janelas).
- No demo (`MockEngine`), cada janela já tem seu próprio `WindowStream` e sua própria
  telemetria (`fps`, `latência` por janela), e a tela **Em execução** abre um card por
  janela com controles independentes. A evolução para `WindowSession` explícita no domínio
  acompanha a Fase 2.

### ADR-006 — Interface

- Casca React + TypeScript + TailwindCSS + shadcn/ui, i18n com **pt-BR, inglês e espanhol**.
- Identidade THEROVERSE (ver `DESIGN.md`): cosmos escuro, `Space Grotesk` + `Plus Jakarta
  Sans` + `JetBrains Mono`, zona espectral exclusiva do Hermes em carmim `#F43F5E`.
- Método: skill `impeccable` (Operate; `PRODUCT.md` + `DESIGN.md`; verificação renderizada;
  estados vazios/erro/carregando; `prefers-reduced-motion`; contraste AA).
- **Protótipo de controle atual** (`apps/desktop/`): a casca já roda com um motor simulado
  (`MockEngine`, "modo demonstração") atrás da porta `HermesEngine`, sem tocar no caminho
  quente de vídeo/input. Estrutura em camadas:
  - `src/domain/` — contextos DDD (discovery, session, window, clipboard, transfer, apps);
  - `src/application/` — porta `HermesEngine`, providers React (Hermes, Settings, Navigation);
  - `src/infrastructure/` — `MockEngine` (substituído pela ponte nativa nas Fases 2–4);
  - `src/components/` + `src/features/` — UI (primitivos shadcn/Radix, marca, telas);
  - `src/locales/` + `src/lib/i18n.ts` — pt-BR, en, es (en/es tipados contra o catálogo pt-BR).
  O motor real entra trocando apenas a implementação de `HermesEngine`; nenhuma tela muda.
  Rodar: `npm install && npm run dev` (build: `npm run build`; tipos: `npm run typecheck`).

### ADR-007 — Apps instalados no Mac e atalhos no menu do Ubuntu

- **Catálogo**: a tela **Apps do Mac** lista o que está instalado no Mac conectado
  (`InstalledApp`), com busca, filtros (Todos/Aplicativos/Sistema/Emulador/Especiais) e
  agrupamento. Inclui Finder (`/System/Library/CoreServices/Finder.app`) e Lixeira
  (`~/.Trash`), que não são bundles em `/Applications`. Glifos são neutros (Lucide) por
  família de app, não os ícones reais de marca.
- **Origem dos dados**: `refreshApps()` → evento `{type:'apps', apps}`. No motor nativo o
  servidor do Mac varre as pastas de aplicativos (mesma lógica de
  `scripts/mac/list-installed-apps.py`: LaunchServices/pastas + `InfoPlist.loctable` +
  `pgrep` para "em execução"). O `MockEngine` usa um snapshot real do MacBook
  (`src/infrastructure/demo-apps.ts`, 89 itens) e marca o modo como demonstração.
- **Abrir no Mac**: `openApp(appId)` pede ao servidor abrir/trazer o app para frente
  (no motor real: `open -b <bundleId>` ou `open <path>`); a janela entra no catálogo de
  janelas e o fluxo por janela segue o protocolo normal.
- **Atalho no menu do Ubuntu**: `createAppShortcut(appId)` gera um arquivo `.desktop`
  freedesktop em `$XDG_DATA_HOME/applications` (padrão `~/.local/share/applications`),
  nome `hermes-<deviceId>-<appId>.desktop`, com
  `Exec=hermes --device <deviceId> --app <appId>`, `Icon=hermes`, `Terminal=false`,
  `Categories=Network;RemoteAccess;` e `StartupWMClass=Hermes`. O builder é uma função
  pura do domínio (`src/domain/apps/launcher-shortcut.ts`) compartilhada entre mock e
  ponte nativa; a ponte real grava o arquivo e roda `update-desktop-database` quando
  disponível. `removeAppShortcut(appId)` apaga o arquivo. O atalho é só porta de entrada:
  o cliente nativo (Moonlight forkado) continua sendo quem conecta e abre a janela.
- **Honestidade no demo**: no navegador não há escrita no sistema de arquivos; o
  `MockEngine` gera o mesmo descritor, guarda os atalhos em `localStorage`
  (`hermes.demoShortcuts`) e a UI deixa explícito que o `.desktop` foi apenas simulado.

### ADR-008 — Resolução, DPI e redimensionamento de janela

- **Captura em pixels nativos, sempre.** O tamanho de captura é
  `frame(pt) × backingScaleFactor` da tela onde a janela está (Retina 2×: ex. 700×468 pt
  → 1404×936 px). Nunca dar upscale no `SCStream`. Usar
  `SCContentFilter.pointPixelScale × contentRect` (macOS 14+) — o `SCDisplay.width`
  retornou points no macOS 27.2.1 (ver Spike 0).
- **Um único escalonamento, na GPU do cliente**, quando o tamanho da janela local difere
  do capturado; letterbox quando o aspecto mudar. Texto nítido: preferir 4:4:4 e bitrate
  alto quando o cliente suportar.
- **Minimizar no cliente Ubuntu:** é local — pausa decode/render, mantém heartbeat e
  pede um IDR ao restaurar. Minimizar no Mac (`miniaturize`) corta o stream (Spike 0).
- **Maximizar:** negociação de tamanho — o cliente envia os pixels físicos desejados; o
  servidor redimensiona a janela no Mac via Accessibility (points = px / escala), o app
  refaz o layout e o servidor reconfigura `SCStream`/encoder e força keyframe.
  **Fallback** (sem Acessibilidade ou app que não redimensiona): só escalar no cliente
  com letterbox. A escala deve derivar do display da janela, não só da tela principal.
- **Pendente de validação no Mac:** resize via AX e reconfiguração do stream sem
  derrubar a sessão (exige permissão de Acessibilidade, ainda não concedida).

### ADR-009 — Diálogos, modais e entrada segura (fallback do Risco A)

- **Captura isolada é o caminho principal** (popups do mesmo processo aparecem: menus,
  menu de contexto, sheet, popover). **Não aparecem**: janelas modais separadas do app
  (`NSAlert` L8), tooltips (não observado) e diálogos de outros processos (sistema).
- **Watcher de diálogos** (`DialogWatcher.swift` no Spike 0; porta para o fork do
  Sunshine na Fase 1): detecta via `CGWindowList` janelas de sistema (agentes de
  autenticação têm prioridade) e modais do app (mesmo PID, janela diferente da principal,
  `layer` 1..99, `alpha > 0.05`, tamanho mínimo). Pode haver mais de um diálogo ativo,
  cada um com sua captura.
- **Ordem de captura:** (1) se a janela do diálogo for capturável isoladamente pelo
  ScreenCaptureKit, capturar a **janela do diálogo** (pixels nativos, alfa, encoder nunca
  vê a tela); (2) fallback: capturar o **display inteiro** em pixels nativos e **recortar
  no servidor antes do encoder** (nunca enviar a tela inteira nem confiar no cliente para
  recortar). O recorte usa bounds reais da janela (não centro fixo), pares e limitados ao
  display; para janelas com margem de sombra, refinar com `AXPosition`/`AXSize` (exige
  Acessibilidade) ou máscara — validado no Spike 0 que `SecurityAgent` tem bounds exatos
  e `NSAlert` tem margem no crop por display.
- **Diagnóstico:** detecção por heurística de dono/layer/PID, validada no macOS 27.2.1.
  Accessibility (`AXModal`, `AXDialog`, `AXSecureTextField`) entra como enriquecimento
  quando concedida. Painéis fora do processo (ex.: `OpenAndSavePanelService` de
  abrir/salvar) precisam ser mapeados na Fase 1. Durante o prompt do `SecurityAgent`, o
  `CGWindowList` `onScreenOnly` esconde outras janelas (escudo) — manter diálogos já
  conhecidos até a janela deixar de existir.
- **Exibição no cliente:** o recorte aparece em destaque (card/overlay) com o tamanho
  real da janela; o cliente só vê o diálogo, nunca o fundo da tela. Alertas estáticos
  geram frames `idle` na captura por janela: o servidor mantém o último frame completo.
- **Entrada e Secure Input:** `IsSecureEventInputEnabled()` é consultado antes de
  encaminhar input; se ligado, o cliente entra em **somente leitura** com o aviso
  “ação necessária no Mac”. Validado no Spike 0 que o macOS liga Secure Input enquanto
  o prompt de senha está aberto. Autenticação acontece sempre no Mac; Hermes nunca
  captura, loga ou encaminha senha. Input sintético em diálogos com Secure Input não
  foi validado (sem Acessibilidade): tratar como bloqueado.
- **Privacidade:** diálogos do sistema são **opt-in** e conservadores; não persistir
  frames (só metadados), limpar buffers, não logar conteúdo.

### ADR-010 — Visibilidade da janela no Mac (ocultação e display virtual)

- O Spike 0 mostrou que **janela coberta** (por outras janelas do Mac) continua sendo
  capturada isolada a ~29 fps, sem perda — é o caso normal e desejado: o usuário pode
  trabalhar na frente enquanto o Hermes transmite janelas atrás.
- Ocultar a janela da tela física **não é viável** com APIs públicas mantendo tempo real:
  fora da tela → throttle (~1 fps); `miniaturize` congela; `orderOut` derruba o stream
  (-3808); `alpha 0` → frames pretos; tela bloqueada → 0 frames. Sessões gráficas
  separadas não existem no macOS (um único WindowServer); Spaces não resolvem.
- **Decisão:** v1 mantém a janela **visível no Mac** (pode ficar coberta), com a
  limitação documentada no README e na tela de permissões. “Modo headless” com display
  virtual (`CGVirtualDisplay`, API privada) fica adiado/experimental e só entra se houver
  decisão explícita posterior.

## Topologia de repositórios (proposta)

```
/projects/hermes                  → repo theroverse/hermes
├── PRODUCT.md / DESIGN.md        → produto e sistema visual (impeccable)
├── plano-hermes.md               → plano original
├── docs/                         → arquitetura, resultados do spike, setup do Mac
├── spikes/spike0-window-capture/ → utilitário Swift do Spike 0
├── apps/desktop/                 → casca React (a partir da Fase 2, sobre contrato do motor)
├── packages/                     → protocolo (fonte única), domínio, i18n (quando a fase pedir)
└── scripts/                      → build/empacotamento

Fork 1: theroverse/Sunshine          → servidor macOS (captura por janela + protocolo)
Fork 2: theroverse/moonlight-qt      → cliente desktop (engine + ponte para a casca React)
Fork 3: theroverse/moonlight-android → Fase 5
Fork 4: theroverse/moonlight-ios     → Fase 5
```

Os forks ficam em repositórios próprios para facilitar rebase com o upstream; o repo
Hermes referencia commits/tags deles nos scripts de build.

## Fases e critérios de saída

| Fase | Entrega | Critério |
|---|---|---|
| **Spike 0** | Utilitário Swift + relatório `docs/spike-0-results.md` | ✅ concluído em 2026-12-22: Riscos A e B respondidos com código rodando no Mac + fallback de diálogos validado |
| **1** | Fork Sunshine compilando no Mac; captura 1 janela; Moonlight no Ubuntu recebe; mouse/teclado na janela | Usar um app do Mac no Ubuntu com latência aceitável + teste manual |
| **2** | Lista de janelas, multi-janela, janela nativa no cliente, estado sincronizado; casca React + i18n | Abrir/fechar/minimizar/focar espelhados; título igual |
| **3** | Clipboard two-way (texto → imagem), anti-loop, toggle | Copiar/colar nos dois sentidos sem eco; desligar funciona |
| **4** | Compartilhar com Hermes (menu do sistema), escolha de dispositivo, aceite no destino, progresso | Aceite obrigatório; recusa não transfere nada |
| **5** | Clientes Android e iOS (Moonlight Android/iOS), toque, teclado, controle | App do Mac usado no celular/tablet |
| **6** | Redimensionamento, ícone do app, descoberta automática, reconexão, instaladores | `.dmg`, `.deb`, `.rpm`, `.exe` instalando e rodando |
| **7** | Repositório público GPLv3, README, GitHub Pages, entrada no THEROVERSE, issues | Página publicada e issues abertas |
