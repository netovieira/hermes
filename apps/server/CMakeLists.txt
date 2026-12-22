cmake_minimum_required(VERSION 3.24)
project(HermesEngine STATIC)

# Alvo de biblioteca estática do core do Sunshine, vinculado ao app Hermes.
# Compila apenas os módulos essenciais (captura, encode, controle, RTSP),
# sem UI Qt, web UI, tray, instaladores ou empacotamento.
#
# Este CMakeLists.txt é um esqueleto inicial. O build completo da biblioteca
# estática hermes_engine depende de integrar os fontes do Sunshine
# (engines/sunshine/src) com as dependências CPM (FFmpeg, Boost, etc.).
#
# Quando o remote theroverse/Sunshine estiver disponível, este arquivo deve
# ser substituído por um git submodule apontando para ele.

set(CMAKE_CXX_STANDARD 23)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

# Diretório dos fontes do Sunshine (vendored no repositório Hermes).
set(SUNSHINE_SOURCE_DIR "${CMAKE_CURRENT_SOURCE_DIR}/../engines/sunshine/src")

# TODO: adicionar os fontes essenciais do Sunshine ao alvo hermes_engine.
# Exemplo (não exaustivo):
#   src/config.cpp, src/logging.cpp, src/video.cpp, src/rtsp.cpp,
#   src/stream.cpp, src/confightlp.cpp, src/nvhttp.cpp,
#   src/platform/macos/sc_capture.mm, src/platform/macos/sc_capture_loop.cpp,
#   src/platform/macos/display.mm, src/platform/macos/vt_encoder.mm, ...
#
# As dependências CPM (FFmpeg, Boost, lizardbyte-common, etc.) devem ser
# resolvidas através do CMake do próprio Sunshine.

add_library(hermes_engine STATIC
    "hermes/hermes_engine_api.mm"
)

target_include_directories(hermes_engine PRIVATE
    "${SUNSHINE_SOURCE_DIR}"
    "${SUNSHINE_SOURCE_DIR}/platform/macos"
    "${SUNSHINE_SOURCE_DIR}/hermes"
)

# Frameworks do macOS necessários pelo ScreenCaptureKit e AppKit.
target_link_libraries(hermes_engine
    "-framework ScreenCaptureKit"
    "-framework AppKit"
    "-framework CoreMedia"
    "-framework CoreVideo"
    "-framework CoreGraphics"
    "-framework Foundation"
)

# Definições de compilação.
target_compile_definitions(hermes_engine PRIVATE
    SUNSHINE_PLATFORM="macos"
    PROJECT_NAME="Hermes"
    PROJECT_VERSION="0.1.0"
)

target_compile_options(hermes_engine PRIVATE
    -Wall
    -Wno-sign-compare
    -fobjc-arc
)
