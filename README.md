# Hermes

> O mensageiro que atravessa mundos. Abra aplicativos que rodam no seu Mac como janelas
> nativas em outro dispositivo — Ubuntu, Windows, Android, iPhone ou iPad.

Projeto open source do ecossistema [THEROVERSE](https://theroverse.github.io/) · Licença GPLv3.

## O que é

O aplicativo roda no **Mac de verdade**. O Mac captura a janela do app, transmite o vídeo
pela rede local e o cliente mostra esse vídeo dentro de uma janela nativa própria,
devolvendo mouse, teclado, toque e comandos de janela.

## O que não é

- Não é emulador de macOS, não é máquina virtual e não traduz binários.
- Não roda app de Mac sem um Mac ligado, com o Hermes servidor aberto e o app aberto.
- iPhone/iPad são somente clientes; o servidor é sempre o Mac.

## Base

- **Servidor**: fork do [Sunshine](https://github.com/LizardByte/Sunshine) (macOS, `.dmg`).
- **Clientes**: forks do [Moonlight](https://github.com/moonlight-stream) (`.deb`, `.rpm`, `.exe`, Android, iOS).
- Captura, codec, transmissão, decode e input **não** são reimplementados.
- O que o Hermes adiciona: transmissão **por janela**, várias janelas simultâneas, estado
  de janela sincronizado, clipboard two-way, e **Compartilhar com Hermes** com aceite no destino.

## Estado atual

| Etapa | Status |
|---|---|
| Casca React (plano de controle, **modo demonstração**) | ✅ telas, i18n pt-BR/en/es, identidade THEROVERSE e porta `HermesEngine` com `MockEngine` em `apps/desktop/` |
| Spike 0 — captura de janela isolada (Risco A) e múltiplas janelas (Risco B) | 🔄 código pronto em `spikes/spike0-window-capture/`; falta rodar no Mac |
| Fase 1 — fork do Sunshine + 1 janela no cliente Ubuntu | ⏳ bloqueada pelo Spike 0 |
| Fases 2–7 | ⏳ ver `plano-hermes.md` e `docs/architecture.md` |

## Estrutura

```
plano-hermes.md                  plano detalhado de implementação
PRODUCT.md / DESIGN.md           verdade do produto e sistema visual (skill impeccable)
docs/architecture.md             ADRs, contextos DDD, protocolo, topologia
docs/upstream-notes.md           achados do código do Sunshine e do Moonlight-qt
docs/mac-setup.md                como preparar o MacBook (Xcode, SSH, permissões)
docs/spike-0-results.md          modelo para registrar os resultados do Spike 0
apps/desktop/                    casca React (plano de controle; hoje com MockEngine)
spikes/spike0-window-capture/    utilitário Swift (CGWindowList + ScreenCaptureKit + AVAssetWriter)
scripts/mac/check-environment.sh diagnóstico do Mac
```

## Casca React (modo demonstração)

A interface do plano de controle roda hoje no navegador com dados simulados
(`MockEngine`), atrás da porta `HermesEngine` — o motor nativo (Sunshine + Moonlight)
substitui a implementação sem mudar as telas.

```bash
npm install
npm run dev        # http://localhost:5173
npm run typecheck
npm run build
```

Requisitos: Node.js ≥ 20. Fluxo para explorar: **Dispositivos** → conceder as permissões
simuladas → **Conectar** → **Janelas** → abrir/focar/minimizar/fechar → **Em execução**,
**Compartilhar** (oferta com aceite, pedido recebido simulado) e **Configurações**
(clipboard, idioma, reduzir movimento).

## Spike 0 — como rodar (no Mac)

```bash
cd spikes/spike0-window-capture
swift build -c release
.build/release/hermes-spike0 permissions
.build/release/hermes-spike0 list
```

O roteiro completo dos testes manuais (Risco A e Risco B) está em
[`spikes/spike0-window-capture/README.md`](spikes/spike0-window-capture/README.md).
Os resultados vão em [`docs/spike-0-results.md`](docs/spike-0-results.md).

## Desenvolvimento

- Identificadores, arquivos e funções em **inglês**; comentários e anotações em **pt-BR**.
- Interface em **pt-BR, inglês e espanhol**.
- Arquitetura e decisões: [`docs/architecture.md`](docs/architecture.md).
- Sistema visual: [`DESIGN.md`](DESIGN.md).

## Licença

[GPL-3.0-or-later](LICENSE). Herda a licença do Sunshine e do Moonlight.
