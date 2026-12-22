# Spike 0 — Captura de janela isolada (macOS)

Utilitário **isolado** (não é fork, não faz streaming, não substitui Sunshine/Moonlight)
para responder com código rodando, no Mac, as duas perguntas que travam o fork:

- **Risco A** — menus suspensos, popups, tooltips e diálogos aparecem quando capturamos
  uma janela isolada com `SCContentFilter(desktopIndependentWindow:)`?
- **Risco B** — o macOS consegue alimentar **duas ou mais** `SCStream`s de janelas
  diferentes ao mesmo tempo, cada uma com resolução/taxa próprias? (E, no protocolo,
  isso vira sessões separadas ou multiplexação? A parte de captura é respondida aqui;
  a de protocolo é analisada no código do Sunshine.)

APIs usadas (todas oficiais, macOS 13+): `CGWindowListCopyWindowInfo`, `SCShareableContent`,
`SCContentFilter(desktopIndependentWindow:)`, `SCStream`, `AVAssetWriter`.

O pacote tem dois executáveis:

- `hermes-spike0` — `list`, `record`, `multi`, `frames`, `permissions`.
- `hermes-spike-target` — app controlado que abre 1 ou 2 janelas animadas e, via
  arquivo de gatilho, abre sozinho menu suspenso, sheet, diálogo modal, popover e menu
  de contexto. Serve para testar o Risco A sem depender de cliques nem de Acessibilidade,
  e o Risco B com duas janelas de conteúdo distinto.

## Teste automatizado (recomendado)

Requer sessão gráfica **desbloqueada** (com a tela bloqueada o ScreenCaptureKit não
entrega frames) e Terminal com permissão de Gravação de Tela. Rode no Terminal do Mac:

```bash
cd spikes/spike0-window-capture
swift build -c release
bash scripts/risk-a.sh   # Risco A → out/risk-a/ (risk-a.mov, frames/*.png, logs)
bash scripts/risk-b.sh   # Risco B → out/risk-b/ (summary.json, window-*.png, logs)
```

- `risk-a.sh` abre o alvo, grava 18 s com `record`, dispara a sequência 2 s depois e
  extrai um PNG por momento (`frame-map.txt` mapeia rótulo → tempo no `.mov`).
- `risk-b.sh` abre duas janelas animadas e roda `multi` por 10 s; `summary.json` traz
  os frames por janela e um PNG de evidência de cada fluxo.
- Via SSH, processos não herdam a permissão de Gravação de Tela do Terminal; dispare o
  `.command` com `open -a Terminal ...` ou rode no Terminal local.

## Pré-requisitos no Mac

- macOS 13 (Ventura) ou superior, **Xcode completo** (não só Command Line Tools).
- Permissão de **Gravação de Tela** para o Terminal (ou iTerm) que roda o binário:
  Ajustes do Sistema → Privacidade e Segurança → Gravação de Tela.
- Rode a partir de uma sessão gráfica logada (Terminal local). Via SSH, o TCC pode não
  enxergar a permissão; se acontecer, use `launchctl asuser $(id -u) ...` ou rode no Terminal.

## Build

```bash
cd spikes/spike0-window-capture
swift build -c release
BIN=.build/release/hermes-spike0
```

## Teste manual — Risco A (menus, popups e diálogos)

1. Permissão:
   ```bash
   $BIN permissions
   ```
   Esperado: `screen recording permission: granted`. Se não estiver, habilite e rode de novo
   (o macOS pode pedir para reabrir o Terminal).
2. Abra um app real com conteúdo dinâmico — sugestão: **TextEdit** com um documento aberto
   (ou Notas/Safari). Rode:
   ```bash
   $BIN list
   ```
   Anote o `id` da janela do app (linha com `share=yes`). Popups/menus aparecem como linhas
   com `layer` maior que 0 e o mesmo `pid` do app.
3. Inicie a gravação (30 s é suficiente):
   ```bash
   $BIN record --window <id> --seconds 30 --out out/risk-a.mov
   ```
4. Durante os 30 s, no app alvo, faça nesta ordem e conte 2 s entre cada ação:
   - digite/edite texto na janela (baseline);
   - abra um **menu suspenso** (ex.: menu Format);
   - abra um **diálogo** que seja sheet da janela (ex.: File → Page Setup/Save) e feche;
   - abra um **diálogo separado** se possível (ex.: Preferences/About) e feche;
   - abra um **menu de contexto** (clique com botão direito) e um **tooltip** (passe o mouse);
   - digite mais texto na janela.
5. Com o menu aberto, rode em outro Terminal:
   ```bash
   $BIN list --json > out/risk-a-windows.json
   ```
   O JSON mostra se o menu/popup é uma janela separada (id/layer/pid próprios).
6. Abra `out/risk-a.mov` no QuickTime e **anote o que apareceu**:
   - texto digitado aparece? (captura básica funciona)
   - menu suspenso aparece? sheet aparece? diálogo separado aparece? menu de contexto? tooltip?
   - se algo não aparece, a janela correspondente está no `list --json` com qual `layer`/`pid`?

## Teste manual — Risco B (múltiplas janelas simultâneas)

1. Abra **três** janelas distintas com movimento contínuo, de preferência de apps
   diferentes (ex.: vídeo rodando no Safari/QuickTime, Terminal com `top`/`yes > /dev/null`,
   TextEdit digitando). Rode `$BIN list` e anote os três ids `share=yes`.
2. Linha de base (uma janela só, mesmo fps):
   ```bash
   $BIN record --window <id1> --seconds 20 --out out/baseline.mov --fps 30
   ```
   Anote o `measuredFps` e os frames `dropped`.
3. Prova com três streams simultâneas, uma `SCStream` por janela:
   ```bash
   $BIN multi --windows <id1>,<id2>,<id3> --seconds 20 --out-dir out/risk-b --fps 30
   ```
4. Compare `out/risk-b/summary.json` com a linha de base:
   - cada stream entrega perto de 30 fps? caiu em relação à linha de base?
   - apareceu `error` em algum stream?
   - `aggregateFps` ≈ soma dos fps individuais?

## O que cada resultado significa

| Observação | Leitura |
|---|---|
| Menus/diálogos não aparecem no `.mov` | Limitação confirmada da captura isolada. Saídas: compor janelas filhas do mesmo `pid` (popups têm `layer`/id próprios no `list`), capturar região, ou aceitar e documentar na v1. |
| Menus/diálogos aparecem | `SCContentFilter(desktopIndependentWindow:)` cobre o caso; seguir com captura isolada. |
| N streams entregam fps cheio | Um fluxo de captura por janela é viável; no Sunshine, decidir entre N sessões ou multiplexação sobre uma conexão (próximo passo: ler o código do Sunshine). |
| fps despenca com 2–3 streams | Limitar nº de janelas simultâneas ou investigar composição/stream único; registrar o limite medido. |

## Resultado

Preencher `docs/spike-0-results.md` (raiz do repo) com os números e a resposta de cada risco.
**Só avançar para a Fase 1 (fork do Sunshine) depois que os dois riscos estiverem respondidos.**
