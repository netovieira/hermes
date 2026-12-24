# Validação de TCC — Hermes no macOS

Este documento é o **roteiro de validação manual** para o autor executar no
seu Mac. A validação é feita pelo autor; este documento apenas descreve os
passos. Não declare TCC validado sem o retorno do autor.

## Escopo

Esta validação cobre apenas a **validação de TCC** (Passos 1–4), que pode ser
feita agora com o estado atual do repositório.

A **validação ponta a ponta** (Passos 5–9) requer que os itens 3–7 do
prompt estejam implementados (catálogo real, open_app, open_window,
controle de janela, casca com dados reais). Não tente executar os Passos 5–9
antes desses itens estarem prontos.

## Objetivo da validação de TCC

Confirmar que:
1. O Hermes.app compila e abre no Mac.
2. `hermes_engine_init()` é chamado de verdade e retorna `HERMES_OK`.
3. As permissões de macOS (Gravação de Tela e Acessibilidade) são
   concedidas ao **Hermes.app** — nunca ao Sunshine como processo separado.
4. Apenas "Hermes" aparece nas listas de privacidade do macOS.

## Pré-requisitos

- macOS 27.2.1 ou superior (Apple Silicon).
- Repositório Hermes clonado: `/Users/anthero/hermes`.
- Fork do Sunshine vendored em `engines/sunshine/` (commit base `63ef8c9f4`).
- Python 3.12.16 instalado via `brew install python@3.12`.
- CMake e Ninja instalados.
- Xcode Command Line Tools instalados (para `swift build`).

## Passo 1 — Compilar a biblioteca estática do motor (hermes_engine)

No Mac, execute:

```bash
cd /Users/anthero/hermes/engines/sunshine/build
rm -rf CMakeCache.txt CMakeFiles
PATH=/opt/homebrew/bin:$PATH cmake -G Ninja -DCMAKE_BUILD_TYPE=Release -DPython_EXECUTABLE=/opt/homebrew/bin/python3.12 ..
ninja hermes_engine
```

Resultado esperado: `libhermes_engine.a` linkada sem erros (apenas avisos de
versão do macOS, que são esperados).

## Passo 2 — Compilar o app Hermes

Compile o app Hermes:

```bash
cd /Users/anthero/hermes/apps/server
swift build
```

Resultado esperado: `Build complete!` com apenas avisos de versão do macOS.

O executável fica em:
`/Users/anthero/hermes/apps/server/.build/out/Products/Debug/HermesServer`

## Passo 3 — Abrir o Hermes.app e verificar inicialização

Execute:

```bash
cd /Users/anthero/hermes/apps/server
timeout 5 .build/out/Products/Debug/HermesServer 2>&1; echo "EXIT=$?"
```

Resultado esperado:
- Log: `[info] Hermes engine: inicializando core do Sunshine (vinculado estaticamente)`
- O processo é interrompido pelo `timeout 5` (EXIT=124), o que é esperado
  porque o `RunLoop` mantém o app vivo.

Isso prova que `hermes_engine_init()` é chamado de verdade e retorna `HERMES_OK`.

## Passo 4 — Conceder permissões ao Hermes e verificar TCC

### 4a. Gravação de Tela

No Mac:

1. Abra **Ajustes do Sistema → Privacidade e Segurança → Gravação de Tela**.
2. Verifique se **Hermes.app** aparece na lista.
3. Se não aparecer, clique em **+** e adicione o executável Hermes.
4. Ative a chave ao lado de Hermes.app.
5. **Confirme que apenas "Hermes" aparece na lista** — nenhum processo
   chamado "Sunshine" ou "Moonlight" deve estar presente.

### 4b. Acessibilidade

No Mac:

1. Abra **Ajustes do Sistema → Privacidade e Segurança → Acessibilidade**.
2. Verifique se **Hermes.app** aparece na lista.
3. Se não aparecer, clique em **+** e adicione o executável Hermes.
4. Ative a chave ao lado de Hermes.app.
5. **Confirme que apenas "Hermes" aparece na lista** — nenhum processo
   chamado "Sunshine" ou "Moonlight" deve estar presente.

## Validação ponta a ponta (apenas quando itens 3–7 estiverem prontos)

Os passos abaixo exigem que o catálogo real, open_app, open_window,
controle de janela e casca com dados reais estejam implementados. Não tente
executá-los antes disso.

### Passo 5 — Executar o cliente Hermes noutro sistema (Ubuntu)

1. No Ubuntu do autor (mesma rede local), instale o cliente Hermes.
2. Abra o cliente Hermes.
3. Ele deve aparecer como cliente (papel automático, sem alternância manual).
4. Clique em **"Procurar novamente"** para descobrir o Mac na rede.
5. O Mac deve aparecer como dispositivo disponível.
6. Clique em **"Conectar"**.

### Passo 6 — Ver catálogo de apps do Mac

Após conectar:

1. No cliente Hermes, vá para a tela **"Apps do Mac"**.
2. Deve aparecer a lista de aplicativos instalados no Mac (Finder, Safari,
   Terminal, TextEdit, etc.).
3. Cada app deve mostrar nome real e ícone real — nenhum dado simulado.

### Passo 7 — Abrir um app do Mac pelo cliente

1. Na tela "Apps do Mac", clique em um app (ex.: "TextEdit").
2. O app deve abrir no Mac (ou trazer para frente se já estiver aberto).
3. No cliente, o app deve aparecer como "Em execução".

### Passo 8 — Abrir janela e controlar

1. Na tela "Janelas" do cliente Hermes, selecione a janela do app aberto.
2. Clique em **"Abrir janela"**.
3. O fluxo de vídeo da janela deve iniciar (apenas a janela, não o desktop inteiro).
4. Teste controle: **"Focar"**, **"Minimizar"**, **"Restaurar"**, **"Fechar"**.
5. Cada ação deve afetar a janela no Mac em tempo real.

### Passo 9 — Verificar permissões apenas para Hermes

Após todos os testes, volte aos Ajustes do Sistema:

1. **Privacidade e Segurança → Gravação de Tela**: confirme que apenas
   "Hermes" está na lista.
2. **Privacidade e Segurança → Acessibilidade**: confirme que apenas
   "Hermes" está na lista.
3. Não deve haver qualquer entrada para "Sunshine" ou "Moonlight".

## O que reportar de volta

Se algo divergir, reporte ao agente com:
1. Print da lista de permissões do macOS (Gravação de Tela e Acessibilidade).
2. Log do app Hermes (saída do console ao executar).
3. O passo exato onde parou e a mensagem de erro.
4. Screenshot da tela do cliente Hermes mostrando o que aparece.

Não declare TCC validado sem este retorno.
