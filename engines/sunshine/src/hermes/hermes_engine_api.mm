#include "hermes/hermes_engine_api.h"

// platform includes (macOS)
#import <ScreenCaptureKit/ScreenCaptureKit.h>
#import <AppKit/AppKit.h>

// C++ standard
#include <cstring>
#include <memory>
#include <string>
#include <vector>

using namespace std::literals;

// local includes (Sunshine core)
#include "src/config.h"
#include "src/logging.h"
#include "src/platform/macos/sc_capture.h"

namespace {

hermes_event_callback_t g_event_callback = nullptr;
void *g_event_user_ctx = nullptr;

bool g_initialized = false;

void emit_event(hermes_event_type_t type, const hermes_event_payload_t &payload) {
  if (!g_event_callback) {
    return;
  }
  hermes_event_t event {};
  event.type = type;
  event.payload = payload;
  g_event_callback(&event, g_event_user_ctx);
}

}  // namespace

extern "C" {

hermes_error_t hermes_engine_init(void) {
  if (g_initialized) {
    return HERMES_OK;
  }

  BOOST_LOG(info) << "Hermes engine: inicializando core do Sunshine (vinculado estaticamente)"sv;

  // TODO: inicializar config, logging, task pool, mail, video core do Sunshine.
  // Por enquanto apenas marca como inicializado. As funções reais serão
  // preenchidas à medida que a integração com o core do Sunshine avança.

  g_initialized = true;
  return HERMES_OK;
}

void hermes_engine_shutdown(void) {
  if (!g_initialized) {
    return;
  }
  BOOST_LOG(info) << "Hermes engine: encerrando"sv;
  g_initialized = false;
}

void hermes_engine_set_event_callback(hermes_event_callback_t callback, void *user_ctx) {
  g_event_callback = callback;
  g_event_user_ctx = user_ctx;
}

hermes_permission_state_t hermes_engine_permission_state(int permission_key) {
  // Verifica permissões do macOS via ScreenCaptureKit e Accessibility.
  if (permission_key == 0) {  // screen recording
    if (@available(macOS 14.0, *)) {
      if ([SCCapture isAvailable]) {
        return HERMES_PERMISSION_GRANTED;
      }
    }
    return HERMES_PERMISSION_DENIED;
  }
  // Accessibility: verificar via AXAPI (requer permissão para consultar)
  return HERMES_PERMISSION_UNKNOWN;
}

hermes_error_t hermes_engine_request_permission(int permission_key) {
  if (permission_key == 0) {
    // Gravacao de Tela: o macOS exibe o diálogo do sistema automaticamente
    // na primeira tentativa de captura. Aqui apenas registramos a intenção.
    BOOST_LOG(info) << "Hermes engine: solicitando permissão de Gravacao de Tela"sv;
    return HERMES_OK;
  }
  if (permission_key == 1) {
    BOOST_LOG(info) << "Hermes engine: solicitando permissão de Acessibilidade"sv;
    return HERMES_OK;
  }
  return HERMES_ERROR_INVALID_ARG;
}

hermes_error_t hermes_engine_rescan_devices(void) {
  // Descoberta via mDNS/DNS-SD (mesmo caminho do Moonlight). Stub por enquanto.
  BOOST_LOG(info) << "Hermes engine: rescan de dispositivos (stub)"sv;
  return HERMES_OK;
}

hermes_error_t hermes_engine_connect(const char *device_id) {
  if (!device_id) {
    return HERMES_ERROR_INVALID_ARG;
  }
  BOOST_LOG(info) << "Hermes engine: conectando ao dispositivo "sv << device_id;
  // TODO: iniciar sessão de controle ENet + handshake de protocolo.
  return HERMES_OK;
}

hermes_error_t hermes_engine_disconnect(void) {
  BOOST_LOG(info) << "Hermes engine: desconectando"sv;
  return HERMES_OK;
}

hermes_error_t hermes_engine_open_app(hermes_app_id_t app_id) {
  // Abre/traz para frente um app no Mac via `open -b <bundleId>` ou `open <path>`.
  // (app_id pode ser o bundle identifier ou um ID interno do catálogo.)
  (void)app_id;
  BOOST_LOG(info) << "Hermes engine: abrir app (stub, id="sv << app_id << ")"sv;
  return HERMES_OK;
}

hermes_error_t hermes_engine_open_window(hermes_window_id_t window_id) {
  // Inicia captura da janela via SCCapture::initWithWindow:frameRate:
  // (patch cirúrgico já aplicado em sc_capture.mm).
  (void)window_id;
  BOOST_LOG(info) << "Hermes engine: abrir janela para transmissão (stub, id="sv << window_id << ")"sv;
  return HERMES_OK;
}

hermes_error_t hermes_engine_control_window(hermes_window_id_t window_id,
                                             hermes_window_control_action_t action) {
  // Focar, minimizar, restaurar ou fechar via Accessibility (AXAPI).
  (void)window_id;
  (void)action;
  BOOST_LOG(info) << "Hermes engine: controlar janela (stub, id="sv << window_id
                  << ", action="sv << static_cast<int>(action) << ")"sv;
  return HERMES_OK;
}

void hermes_engine_set_clipboard_policy(bool enabled, bool text, bool image) {
  // Fase 3: política de clipboard. Stub por enquanto.
  (void)enabled;
  (void)text;
  (void)image;
}

}  // extern "C"
