# hermes_engine target: biblioteca estática do core do Sunshine vinculada ao app Hermes.
# Compila apenas os módulos essenciais necessários para a API C hermes_engine_*
# (config, logging, captura de janela via ScreenCaptureKit), sem UI Qt, web UI,
# tray, instalador ou empacotamento.
#
# Este arquivo é incluído por cmake/targets/common.cmake após a criação do
# executável sunshine, reutilizando toda a infraestrutura CPM já resolvida
# (Boost, moonlight-common-c, libvirtualhid, libdisplaydevice, etc.).

if(NOT TARGET hermes_engine)
  set(HERMES_ENGINE_SOURCES
      "${CMAKE_SOURCE_DIR}/src/hermes/hermes_engine_api.mm"
      "${CMAKE_SOURCE_DIR}/src/config.cpp"
      "${CMAKE_SOURCE_DIR}/src/logging.cpp"
      "${CMAKE_SOURCE_DIR}/src/stat_trackers.cpp"
      "${CMAKE_SOURCE_DIR}/src/display_device.cpp"
      "${CMAKE_SOURCE_DIR}/src/platform/macos/sc_capture.mm"
      "${CMAKE_SOURCE_DIR}/src/platform/macos/sc_capture_loop.cpp"
      "${CMAKE_SOURCE_DIR}/src/platform/macos/display.mm"
      "${CMAKE_SOURCE_DIR}/src/platform/macos/display_helpers.mm"
      "${CMAKE_SOURCE_DIR}/src/platform/macos/input.cpp"
  )

  add_library(hermes_engine STATIC ${HERMES_ENGINE_SOURCES}
      "${CMAKE_SOURCE_DIR}/build/_deps/libdisplaydevice-src/src/common/factory.cpp"
      "${CMAKE_SOURCE_DIR}/build/_deps/libdisplaydevice-src/src/common/file_settings_persistence.cpp"
      "${CMAKE_SOURCE_DIR}/build/_deps/libdisplaydevice-src/src/common/json.cpp"
      "${CMAKE_SOURCE_DIR}/build/_deps/libdisplaydevice-src/src/common/json_serializer.cpp"
      "${CMAKE_SOURCE_DIR}/build/_deps/libdisplaydevice-src/src/common/logging.cpp"
      "${CMAKE_SOURCE_DIR}/build/_deps/libdisplaydevice-src/src/common/noop_audio_context.cpp"
      "${CMAKE_SOURCE_DIR}/build/_deps/libdisplaydevice-src/src/common/noop_settings_persistence.cpp"
      "${CMAKE_SOURCE_DIR}/build/_deps/libdisplaydevice-src/src/common/retry_scheduler.cpp"
      "${CMAKE_SOURCE_DIR}/build/_deps/libdisplaydevice-src/src/common/types.cpp"
      "${CMAKE_SOURCE_DIR}/build/_deps/libdisplaydevice-src/src/macos/display_power.cpp"
      "${CMAKE_SOURCE_DIR}/build/_deps/libdisplaydevice-src/src/macos/factory.cpp"
      "${CMAKE_SOURCE_DIR}/build/_deps/libdisplaydevice-src/src/macos/json.cpp"
      "${CMAKE_SOURCE_DIR}/build/_deps/libdisplaydevice-src/src/macos/json_serializer.cpp"
      "${CMAKE_SOURCE_DIR}/build/_deps/libdisplaydevice-src/src/macos/mac_api_layer.cpp"
      "${CMAKE_SOURCE_DIR}/build/_deps/libdisplaydevice-src/src/macos/mac_api_utils.cpp"
      "${CMAKE_SOURCE_DIR}/build/_deps/libdisplaydevice-src/src/macos/mac_display_device_general.cpp"
      "${CMAKE_SOURCE_DIR}/build/_deps/libdisplaydevice-src/src/macos/mac_display_device_hdr.cpp"
      "${CMAKE_SOURCE_DIR}/build/_deps/libdisplaydevice-src/src/macos/mac_display_device_modes.cpp"
      "${CMAKE_SOURCE_DIR}/build/_deps/libdisplaydevice-src/src/macos/mac_display_device_primary.cpp"
      "${CMAKE_SOURCE_DIR}/build/_deps/libdisplaydevice-src/src/macos/mac_display_device_topology.cpp"
      "${CMAKE_SOURCE_DIR}/build/_deps/libdisplaydevice-src/src/macos/persistent_state.cpp"
      "${CMAKE_SOURCE_DIR}/build/_deps/libdisplaydevice-src/src/macos/settings_manager_apply.cpp"
      "${CMAKE_SOURCE_DIR}/build/_deps/libdisplaydevice-src/src/macos/settings_manager_general.cpp"
      "${CMAKE_SOURCE_DIR}/build/_deps/libdisplaydevice-src/src/macos/settings_manager_revert.cpp"
      "${CMAKE_SOURCE_DIR}/build/_deps/libdisplaydevice-src/src/macos/settings_utils.cpp"
      "${CMAKE_SOURCE_DIR}/build/_deps/libdisplaydevice-src/src/macos/types.cpp"
  )

  # Todos os include dirs do Boost (CPM baixado pelo Sunshine) para cobrir
  # qualquer header do Boost usado pelos fontes do core (asio, process, format, etc.).
  file(GLOB BOOST_INCLUDE_DIRS "${Boost_SOURCE_DIR}/libs/*/include")
  target_include_directories(hermes_engine BEFORE PRIVATE
      "${CMAKE_SOURCE_DIR}"
      "${CMAKE_SOURCE_DIR}/src"
      "${CMAKE_SOURCE_DIR}/src/platform/macos"
      ${BOOST_INCLUDE_DIRS}
  )

  # Linka contra os targets CPM já resolvidos pelo Sunshine para herdar
  # include directories (Boost headers, libdisplaydevice, etc.) e bibliotecas.
  target_link_libraries(hermes_engine
      Boost::log
      Boost::filesystem
      Boost::program_options
      Boost::format
      Boost::asio
      libvirtualhid::libvirtualhid
      "-framework ScreenCaptureKit"
      "-framework AppKit"
      "-framework CoreMedia"
      "-framework CoreVideo"
      "-framework CoreGraphics"
      "-framework Foundation"
      "-framework IOKit"
      "-framework AVFoundation"
  )

  # libdisplaydevice headers (CPM baixado pelo Sunshine).
  target_include_directories(hermes_engine PRIVATE
      "${CMAKE_SOURCE_DIR}/build/_deps/libdisplaydevice-src/src/common/include"
      "${CMAKE_SOURCE_DIR}/build/_deps/libdisplaydevice-src/src/macos/include"
      "${CMAKE_SOURCE_DIR}/build/_deps/json-src/include"
  )

  target_compile_definitions(hermes_engine PRIVATE
      SUNSHINE_PLATFORM="macos"
      PROJECT_NAME="Hermes"
      PROJECT_VERSION="0.1.0"
      LIBVIRTUALHID_MINIMUM_VERSION="${LIBVIRTUALHID_MINIMUM_VERSION}"
      LIBVIRTUALHID_MACOS_MINIMUM_VERSION="${LIBVIRTUALHID_MACOS_MINIMUM_VERSION}"
      SUNSHINE_ASSETS_DIR="../Resources/assets"
  )

  target_compile_options(hermes_engine PRIVATE
      -Wall
      -Wno-sign-compare
  )

  # hermes_engine depende dos alvos CPM já resolvidos pelo Sunshine.
  foreach(dep ${SUNSHINE_TARGET_DEPENDENCIES})
    add_dependencies(hermes_engine ${dep})
  endforeach()
endif()
