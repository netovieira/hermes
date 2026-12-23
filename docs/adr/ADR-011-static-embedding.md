### ADR-011 — Motor Sunshine vinculado estaticamente dentro do Hermes.app

**Status:** aceito

**Contexto:** O Hermes precisa usar o motor Sunshine (fork) para captura de janela,
encode de vídeo e transmissão RTSP no servidor macOS. O usuário nunca deve ver o nome
"Sunshine", nunca conceder permissão ao Sunshine como processo separado, e nunca
interagir com a UI do Sunshine.

**Alternativas consideradas:**

**(a) Biblioteca estática vinculada no Hermes.app** — O core C++ do Sunshine é
compilado como `libhermes_engine.a` e vinculado ao app Hermes (wrapper nativo macOS,
bundle ID `dev.theroverse.hermes.server`). As permissões TCC do macOS (Gravação de
Tela, Acessibilidade) são concedidas ao Hermes.app apenas.

**(b) Sidecar assinado dentro do bundle do Hermes.app** — O Sunshine roda como
processo filho dentro de `Hermes.app/Contents/Library/LaunchServices/`, assinado com
o mesmo certificado. O TCC do macOS pode ou não tratar o bundle como uma unidade para
permissão de Gravação de Tela; pode exigir permissão separada para o executável
aninhado.

**Decisão:** (a) biblioteca estática vinculada estaticamente.

**Justificativa:**
- Só o Hermes aparece nas permissões TCC do macOS — nenhum processo Sunshine separado.
- Build reproduzível a partir de clone limpo (o hermes.cmake reusa a infraestrutura CPM
  já resolvida pelo Sunshine: Boost, libdisplaydevice, libvirtualhid, json, FFmpeg).
- Caminho de atualização viável: quando o fork `theroverse/Sunshine` estiver disponível,
  o hermes.cmake vira um submodulo git apontando para ele; o alvo `hermes_engine` se
  mantém.
- Não expõe o nome "Sunshine" em nenhum lugar visível ao usuário.

**Riscos mitigados:**
- Vinculação estática de C++ em app Swift via ponte C: resolvido com modulemap/bridging
  header (pendente em HermesEngineBridge.swift).
- Dependências transitivas (libdisplaydevice, Boost, FFmpeg): resolvidas incluindo
  os fontes do libdisplaydevice diretamente no alvo hermes_engine e linkando as
  libs Boost/FFmpeg já baixadas pelo CPM do Sunshine.

**Alternativa registrada se (a) falhar:** (b) sidecar assinado dentro do bundle do
Hermes.app, documentado em docs/engine-embedding.md.
