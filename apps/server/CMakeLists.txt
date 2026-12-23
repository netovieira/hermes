cmake_minimum_required(VERSION 3.24)
project(HermesEngine VERSION 0.1.0 LANGUAGES CXX OBJC)

# Alvo de biblioteca estática do core do Sunshine, vinculado ao app Hermes.
# Compila apenas os módulos essenciais necessários para a API C hermes_engine_*
# (config, logging, captura de janela via ScreenCaptureKit), sem UI Qt, web UI,
# tray, instalador ou empacotamento.
#
# As dependências CPM (Boost, moonlight-common-c, libvirtualhid, etc.) são
# resolvidas aqui mesmo para que o alvo hermes_engine possa ser construído de
# forma autônoma a partir do repositório Hermes.

set(CMAKE_CXX_STANDARD 23)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

include(${CMAKE_CURRENT_SOURCE_DIR}/../../engines/sunshine/cmake/cpm/CPM.cmake)

# --- Dependências CPM mínimas -------------------------------------------------
# Boost é exigido por src/logging.h (Boost.Log).
CPMAddPackage(
  NAME Boost
  GIT_REPOSITORY https://github.com/boostorg/boost.git
  GIT_TAG boost-1.86.0
  OPTIONS "BOOST_BUILD_BINARY_TOOLS=OFF" "BOOST_BUILD_TESTS=OFF" "BOOST_WITH_COROUTINE=OFF" "BOOST_WITH_CONTRACT=OFF" "BOOST_WITH_CONTRACT_TEST=OFF" "BOOST_WITH_COROUTINE2=OFF" "BOOST_WITH_FIBER=OFF" "BOOST_WITH_GRAPH=OFF" "BOOST_WITH_GRAPH_PARALLEL=OFF" "BOOST_WITH_LOG=ON" "BOOST_WITH_MPI=OFF" "BOOST_WITH_PYTHON=OFF" "BOOST_WITH_WAVE=OFF"
)

# moonlight-common-c é exigido por vários headers do core (Input.h, Rtsp.h, etc.).
CPMAddPackage(
  NAME moonlight-common-c
  GIT_REPOSITORY https://github.com/LizardByte/moonlight-common-c.git
  GIT_TAG main
)

# libvirtualhid é exigido por display_device / input no macOS.
CPMAddPackage(
  NAME libvirtualhid
  GIT_REPOSITORY https://github.com/LizardByte/libvirtualhid.git
  GIT_TAG main
)

# --- Diretórios dos fontes do Sunshine (vendored no repositório Hermes) -------
set(SUNSHINE_SOURCE_DIR "${CMAKE_CURRENT_SOURCE_DIR}/../engines/sunshine/src")

# --- Alvo estático hermes_engine ----------------------------------------------
add_library(hermes_engine STATIC
    "hermes/hermes_engine_api.mm"
    "${SUNSHINE_SOURCE_DIR}/config.cpp"
    "${SUNSHINE_SOURCE_DIR}/logging.cpp"
    "${SUNSHINE_SOURCE_DIR}/stat_trackers.cpp"
    "${SUNSHINE_SOURCE_DIR}/display_device.cpp"
    "${SUNSHINE_SOURCE_DIR}/platform/macos/sc_capture.mm"
    "${SUNSHINE_SOURCE_DIR}/platform/macos/sc_capture_loop.cpp"
    "${SUNSHINE_SOURCE_DIR}/platform/macos/display.mm"
    "${SUNSHINE_SOURCE_DIR}/platform/macos/display_helpers.mm"
    "${SUNSHINE_SOURCE_DIR}/platform/macos/input.cpp"
)

target_include_directories(hermes_engine PRIVATE
    "${CMAKE_CURRENT_SOURCE_DIR}/../engines/sunshine"
    "${SUNSHINE_SOURCE_DIR}"
    "${SUNSHINE_SOURCE_DIR}/platform/macos"
    "${Boost_INCLUDE_DIRS}"
    "${moonlight-common-c_SOURCE_DIR}/src"
    "${moonlight-common-c_SOURCE_DIR}/nanors"
    "${moonlight-common-c_SOURCE_DIR}/nanors/deps/obl"
    "${libvirtualhid_SOURCE_DIR}/src/include"
)

# Frameworks do macOS necessários pelo ScreenCaptureKit e AppKit.
target_link_libraries(hermes_engine
    "-framework ScreenCaptureKit"
    "-framework AppKit"
    "-framework CoreMedia"
    "-framework CoreVideo"
    "-framework CoreGraphics"
    "-framework Foundation"
    "-framework IOKit"
    "-framework AVFoundation"
)

# Definições de compilação.
target_compile_definitions(hermes_engine PRIVATE
    SUNSHINE_PLATFORM="macos"
    PROJECT_NAME="Hermes"
    PROJECT_VERSION="0.1.0"
    LIBVIRTUALHID_MINIMUM_VERSION="2026.914.1218.10"
    LIBVIRTUALHID_MACOS_MINIMUM_VERSION="2026.914.1218"
)

target_compile_options(hermes_engine PRIVATE
    -Wall
    -Wno-sign-compare
    -fobjc-arc
)
