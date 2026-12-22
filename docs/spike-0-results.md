# Spike 0 — Resultados (preencher no Mac)

> Enquanto este arquivo estiver com campos `TODO`, o Spike 0 **não** foi concluído e a
> Fase 1 não deve começar.

## Ambiente

- Data: TODO
- macOS (`sw_vers`): TODO
- Chip (`uname -m`): TODO
- Xcode (`xcodebuild -version`): TODO
- Rodou via: [ ] Terminal local  [ ] SSH (`launchctl asuser`)

## Risco A — menus, popups e diálogos na captura isolada

- Janela alvo (app / id): TODO
- `out/risk-a.mov` gerado? frames gravados / fps: TODO

| Elemento | Apareceu no vídeo? | É janela separada no `list --json`? (id/layer/pid) | Observações |
|---|---|---|---|
| Texto digitado (baseline) | TODO | — | |
| Menu suspenso | TODO | TODO | |
| Sheet (diálogo da janela) | TODO | TODO | |
| Diálogo separado (Preferences/About) | TODO | TODO | |
| Menu de contexto (botão direito) | TODO | TODO | |
| Tooltip | TODO | TODO | |

**Resposta do Risco A:** TODO (aparecem / não aparecem / parcialmente — com quais)

**Decisão:** TODO (captura isolada / compor janelas filhas por pid / capturar região / aceitar e documentar)

## Risco B — múltiplas janelas simultâneas

- Janelas usadas (app / id / tamanho): TODO
- Linha de base (1 janela): `measuredFps` = TODO, `droppedFrames` = TODO
- `multi` com N janelas:

| Janela | fps pedido | frames completos | fps medido | erros |
|---|---|---|---|---|
| TODO | 30 | TODO | TODO | TODO |
| TODO | 30 | TODO | TODO | TODO |
| TODO | 30 | TODO | TODO | TODO |

- `aggregateFps`: TODO

**Resposta do Risco B (captura):** TODO

## Análise no código do Sunshine (protocolo)

- O Sunshine aceita mais de uma sessão simultânea? TODO
- Multiplexação de fluxos sobre uma conexão é viável no pipeline dele? TODO
- Decisão (N sessões × multiplexação): TODO

## Conclusão para sair do Spike 0

- [ ] Risco A respondido com vídeo gerado
- [ ] Risco B respondido com números de `summary.json`
- [ ] Decisão de arquitetura registrada em `docs/architecture.md`
- [ ] Próximo passo: Fase 1 — fork do Sunshine compilando no Mac
