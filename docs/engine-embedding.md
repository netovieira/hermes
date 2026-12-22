# Embarcacao do motor Sunshine no servidor Hermes (macOS)

## Objetivo

O motor Sunshine vive **por dentro** do app Hermes no Mac. O usuario nunca ve o nome
"Sunshine", nunca concede permissao ao Sunshine como processo separado, e nunca
interage com a UI do Sunshine. Tudo passa pelo Hermes: a janela do Mac e capturada,
encodada e transmitida sob a identidade do app Hermes, e as permissoes de macOS
(Gravacao de Tela e Acessibilidade) sao concedidas ao Hermes.app.

## Por que biblioteca estatica (nao sidecar/processo separado)

No macOS, as permissoes TCC (Transparency, Consent, and Control) são concedidas
por caminho do executavel / bundle ID:

- **Gravacao de Tela**: Ajustes do Sistema > Privacidade e Seguranca > Gravacao de Tela
- **Acessibilidade**: Ajustes do Sistema > Privacidade e Seguranca > Acessibilidade

Se o Sunshine for lancado como processo separado (sidecar), ele precisaria de suas
proprias permissoes TCC. O usuario teria que conceder permissao tanto ao Hermes
quanto ao Sunshine, expondo o nome "Sunshine" nas listas do sistema — o que o
Hermes nao quer.

Para que apenas o Hermes apareça nas permissoes do macOS, o motor C++ do Sunshine
deve ser **vinculado como biblioteca estatica dentro do app Hermes** (um wrapper
nativo macOS com o nome e bundle ID do Hermes), e nao lancado como processo
separado.

## Estrutura proposta

```
apps/server/ (novo, macOS, Swift/Obj-C + C++)
  HermesApp.swift          -- ponto de entrada, .dmg, menu bar
  HermesEngineBridge.mm    -- ponte Obj-C++ <-> C++ do Sunshine
  HermesEngineAPI.h        -- API C exposta ao wrapper
  Info.plist               -- bundle ID dev.theroverse.hermes.server, permissoes TCC
  Hermes.entitlements      -- com.apple.security.network.server, etc.

engines/sunshine/          -- fork do Sunshine (vendored, ja em repositorio)
  src/                     -- codigo C++ do Sunshine
  cmake/                   -- modulos CMake
  CMakeLists.txt           -- raiz do Sunshine (nao modificada)

engines/sunshine-build/ (novo, gerado no build)
  libhermes_engine.a       -- biblioteca estatica do core do Sunshine
  compile_commands.json
```

## Modificacoes necessarias no Sunshine (aditivas, sem quebrar o upstream)

1. **Novo alvo CMake `hermes_engine`**: produz uma biblioteca estatica contendo
   apenas o core de captura/encode/RTSP/controle, sem a UI Qt, web UI, tray,
   instaladores e empacotamento. Isso reduz o tamanho e evita dependencias
   desnecessarias no app Hermes.

2. **API C `hermes_engine_api.h`**: expõe as operações da porta HermesEngine:
   - `hermes_engine_start()`, `hermes_engine_stop()`
   - `hermes_engine_rescan_devices()`
   - `hermes_engine_connect(device_id)`
   - `hermes_engine_list_windows() -> array de janelas`
   - `hermes_engine_open_window(window_id)`
   - `hermes_engine_control_window(window_id, action)`
   - `hermes_engine_list_apps()`
   - `hermes_engine_open_app(app_id)`
   - Callbacks para eventos (janela aberta/fechada, stream de vídeo, telemetria)

3. **Adaptador de janela**: o `SCCapture` ja tem o patch de captura por janela
   (`initWithWindow:frameRate:`). O adaptador mapeia um `windowId` do protocolo
   Hermes para um `SCWindow` do macOS e inicia/para captura por janela.

4. **Ponte de eventos**: o motor Sunshine emite callbacks C (captura de frame,
   estado de janela, erro de permissao) que o wrapper Obj-C traduz para eventos
   da porta HermesEngine (via delegate/bloco).

## Limite conhecido — TCC do macOS

Mesmo vinculado como biblioteca estatica, o app Hermes precisa que o usuario
conceda Gravacao de Tela e Acessibilidade ao `Hermes.app`. Isso e inevitavel no
macOS e nao e um limite do Sunshine — e um requisito do sistema.

O que e evitavel: o usuario **nao** precisa conceder permissao ao Sunshine como
processo separado, porque nao existe processo separado do Sunshine.

## Alternativa se a vinculacao estatica se mostrar inviavel

Se vincular o Sunshine como biblioteca estatica se mostrar inviavel (por exemplo,
por conflitos de simbolos, dependencias do Qt/web UI que nao podem ser removidas,
ou licencao de vinculacao), a alternativa e o **sidecar com mesmo code signing**:
o Sunshine fica dentro do bundle do Hermes.app (`Hermes.app/Contents/Library/
LaunchServices/Sunshine`), assinado com o mesmo certificado, e o TCC do macOS
tende a tratar o bundle como uma unidade para permissao de Gravacao de Tela.

Nesse caso, o Sunshine e lancado pelo Hermes como processo filho dentro do
seu bundle, e nao como app independente. Isso ainda nao e ideal, pois o TCC pode
exigir permissao separada para o executavel aninhado. Deve-se testar empiricamente
no Mac antes de decidir.

## Critério de aceite desta etapa

O autor abre o Hermes no Mac, concede Gravacao de Tela e Acessibilidade ao
Hermes.app (unico dialogo do sistema), e o servidor inicia sem que o nome
"Sunshine" apareca em nenhuma lista de permissoes ou UI do sistema.

## Próximos passos

1. Criar `apps/server/` com o wrapper nativo macOS.
2. Adicionar alvo `hermes_engine` ao CMake do Sunshine (ou build separado).
3. Implementar `HermesEngineBridge.mm` com a API C.
4. Vincular `libhermes_engine.a` ao app Hermes.
5. Testar que permissoes TCC sao pedidas apenas para o Hermes.
