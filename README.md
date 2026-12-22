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
| Apps do Mac + atalhos no menu do Ubuntu | ✅ tela **Apps do Mac** (catálogo real do Mac no snapshot: 89 itens, com Finder e Lixeira) e criação/remoção de `.desktop` por app — simulado no demo, ponte nativa grava em `~/.local/share/applications` |
| Mac acordado com a tampa fechada na energia | ✅ scripts em `scripts/mac/` (LaunchDaemon `com.theroverse.hermes.keepawake`); falta rodar o instalador com `sudo` uma vez no Mac |
| Spike 0 — captura de janela isolada (Risco A), múltiplas janelas (Risco B) e fallback de diálogos | ✅ concluído no Mac em 2026-12-22 — resultados em [`docs/spike-0-results.md`](docs/spike-0-results.md): menus/sheets/popover aparecem na captura isolada; `NSAlert` e diálogos do sistema não, então foi implementado o watcher de diálogos (janela do diálogo ou display+crop no servidor, com detecção de Secure Input); 2 janelas simultâneas a ~28–29 fps cada |
| Fase 1 — fork do Sunshine + 1 janela no cliente Ubuntu | ⏳ próxima — decisão de transporte registrada (ADR-005) |
| Fases 2–7 | ⏳ ver `plano-hermes.md` e `docs/architecture.md` |

## Estrutura

```
plano-hermes.md                  plano detalhado de implementação
PRODUCT.md / DESIGN.md           verdade do produto e sistema visual (skill impeccable)
docs/architecture.md             ADRs, contextos DDD, protocolo, topologia
docs/upstream-notes.md           achados do código do Sunshine e do Moonlight-qt
docs/mac-setup.md                como preparar o MacBook (Xcode, SSH, permissões)
docs/spike-0-results.md          resultados reais do Spike 0 (Riscos A/B, diálogos, transporte)
apps/desktop/                    casca React (plano de controle; hoje com MockEngine)
spikes/spike0-window-capture/    utilitário Swift (CGWindowList + ScreenCaptureKit + AVAssetWriter)
scripts/mac/check-environment.sh diagnóstico do Mac
scripts/mac/list-installed-apps.py catálogo de apps instalados no Mac (inclui Finder e Lixeira)
scripts/mac/keep-awake-on-ac.sh + plist + install/uninstall  Mac acordado com a tampa fechada na energia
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
simuladas → **Conectar** → **Apps do Mac** (buscar, filtrar, abrir no Mac e criar/remover
atalho `.desktop` do Ubuntu — simulado no demo) → **Janelas** → abrir/focar/minimizar/fechar
→ **Em execução**, **Compartilhar** (oferta com aceite, pedido recebido simulado) e
**Configurações** (clipboard, idioma, reduzir movimento).

## Mac acordado com a tampa fechada (na energia)

O MacBook continua ligado com a tampa fechada **somente enquanto estiver na energia**
(na bateria volta a dormir normalmente). No Terminal local do Mac, uma vez:

```bash
sudo bash ~/hermes/scripts/mac/install-keep-awake.sh
```

Detalhes, verificação e reversão em [`docs/mac-setup.md`](docs/mac-setup.md#5-usar-com-a-tampa-fechada-na-energia).

## Spike 0 — como rodar (no Mac)

```bash
cd spikes/spike0-window-capture
swift build -c release
.build/release/hermes-spike0 permissions
.build/release/hermes-spike0 list
```

O roteiro completo dos testes (Risco A, Risco B, ocultação/ocultação e diálogos) está em
[`spikes/spike0-window-capture/README.md`](spikes/spike0-window-capture/README.md).
Os resultados reais, com números e limitações, estão em
[`docs/spike-0-results.md`](docs/spike-0-results.md).

**Diálogos e Secure Input:** o subcomando `dialogs` detecta modais do app e diálogos do
sistema, captura a janela do diálogo (ou o display inteiro com recorte no servidor antes
do encoder) e registra `secure-input=0/1`. Quando o macOS está em Secure Input, o
cliente deve ficar somente leitura e mostrar “ação necessária no Mac”; a senha é digitada
no próprio Mac (ADR-009 em `docs/architecture.md`).

## Desenvolvimento

- Identificadores, arquivos e funções em **inglês**; comentários e anotações em **pt-BR**.
- Interface em **pt-BR, inglês e espanhol**.
- Arquitetura e decisões: [`docs/architecture.md`](docs/architecture.md).
- Sistema visual: [`DESIGN.md`](DESIGN.md).

## Licença

[GPL-3.0-or-later](LICENSE). Herda a licença do Sunshine e do Moonlight.
