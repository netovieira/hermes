# engines/sunshine — motor do servidor Hermes no Mac

Este diretório contém o **fork do Sunshine** usado como motor interno do servidor Hermes no macOS.

## Como chegou aqui

Inicialmente copiado do clone local em `/Users/anthero/hermes-forks/Sunshine` (branch `hermes/fase1-subpasso1-build`, commit base `63ef8c9f4`). O clone local permanece como a cópia de trabalho principal até que o remote `theroverse/Sunshine` seja criado na organização THEROVERSE.

Quando o remote `theroverse/Sunshine` existir, este diretório deve ser convertido em um submódulo git (`git submodule add`) apontando para `git@github.com:theroverse/Sunshine.git`, e o clone local deve ser deixado de lado.

## Patch do Hermes aplicado

- `src/platform/macos/sc_capture.h` / `sc_capture.mm`: captura por janela isolada via `SCContentFilter initWithDesktopIndependentWindow:` (macOS 13+), aditiva ao caminho de display existente. Veja `docs/upstream-notes.md` na raiz do Hermes.

## Como é consumido pelo Hermes

Conforme `docs/architecture.md` (ADR-001 e ADR-002), o motor é consumido como **artefato de build + fronteira de processo/ponte**. Vídeo, decode, render e captura de entrada ficam no motor nativo; pela fronteira passa só o plano de controle (descoberta, pareamento, catálogo de janelas, foco/minimizar/fechar, clipboard, transferências, configurações).

## Build

Verificado no macOS 27.2.1 (Apple Silicon) com Python 3.12.16:

```
cd engines/sunshine/build
PATH=/opt/homebrew/bin:$PATH cmake -G Ninja -DCMAKE_BUILD_TYPE=Release -DPython_EXECUTABLE=/opt/homebrew/bin/python3.12 ..
ninja
```

Produz `Sunshine.app/Contents/MacOS/Sunshine` (Mach-O arm64, ~29 MB) sem erros.

## Limite conhecido — identidade do macOS (TCC)

As permissões de Gravação de Tela e Acessibilidade do macOS são concedidas por caminho do executável / bundle ID. Se o Sunshine for executado como processo separado (sidecar), ele precisaria de suas próprias permissões TCC, expondo o nome "Sunshine" ao usuário — o que o Hermes não quer.

Para que apenas o Hermes apareça nas permissões do macOS, o motor C++ do Sunshine deve ser **vinculado como biblioteca estática dentro do app Hermes** (um wrapper nativo macOS com o nome e bundle ID do Hermes), e não lançado como processo separado. Essa vinculação ainda não foi implementada e é a próxima etapa de engenharia. Se se mostrar inviável devido a limitações do macOS ou do upstream, deve-se reportar com evidência e alternativas, sem expor o Sunshine ao usuário.
