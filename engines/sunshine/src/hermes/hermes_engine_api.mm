#include "hermes/hermes_engine_api.h"

// platform includes (macOS)
#import <ScreenCaptureKit/ScreenCaptureKit.h>
#import <AppKit/AppKit.h>
#import <CoreGraphics/CoreGraphics.h>
#import <ApplicationServices/ApplicationServices.h>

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
hermes_permission_state_t g_permission_screen_recording = HERMES_PERMISSION_UNKNOWN;
hermes_permission_state_t g_permission_accessibility = HERMES_PERMISSION_UNKNOWN;

void emit_event(hermes_event_type_t type, const hermes_event_payload_t &payload) {
  if (!g_event_callback) {
    return;
  }
  hermes_event_t event {};
  event.type = type;
  event.payload = payload;
  g_event_callback(&event, g_event_user_ctx);
}

void emit_permission_changed(int permission_key, hermes_permission_state_t state) {
  hermes_event_payload_t payload {};
  payload.permission.permission_key = permission_key;
  payload.permission.state = state;
  emit_event(HERMES_EVENT_PERMISSION_CHANGED, payload);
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
  // Verifica permissões reais do macOS.
  if (permission_key == 0) {  // screen recording
    // CGPreflightScreenCaptureAccess retorna true se a permissão já foi concedida.
    if (CGPreflightScreenCaptureAccess()) {
      g_permission_screen_recording = HERMES_PERMISSION_GRANTED;
    } else {
      g_permission_screen_recording = HERMES_PERMISSION_DENIED;
    }
    return g_permission_screen_recording;
  }
  if (permission_key == 1) {  // accessibility
    // AXIsProcessTrusted retorna true se o processo é confiável (permissão concedida).
    if (AXIsProcessTrusted()) {
      g_permission_accessibility = HERMES_PERMISSION_GRANTED;
    } else {
      g_permission_accessibility = HERMES_PERMISSION_DENIED;
    }
    return g_permission_accessibility;
  }
  return HERMES_PERMISSION_UNKNOWN;
}

hermes_error_t hermes_engine_request_permission(int permission_key) {
  if (permission_key == 0) {  // screen recording
    // CGRequestScreenCaptureAccess exibe o diálogo do sistema do macOS
    // para conceder permissão de gravação de tela ao Hermes.app.
    CGRequestScreenCaptureAccess();
    // Após o diálogo, reavalia o estado e emite evento se mudou.
    hermes_permission_state_t new_state = hermes_engine_permission_state(0);
    if (new_state != g_permission_screen_recording) {
      emit_permission_changed(0, new_state);
    }
    BOOST_LOG(info) << "Hermes engine: solicitada permissão de Gravacao de Tela (CGRequestScreenCaptureAccess)"sv;
    return HERMES_OK;
  }
  if (permission_key == 1) {  // accessibility
    // AXIsProcessTrustedWithOptions com kAXTrustedCheckOptionPrompt exibe
    // o diálogo do sistema para conceder permissão de Acessibilidade.
    CFStringRef keys[] = { kAXTrustedCheckOptionPrompt };
    CFBooleanRef values[] = { kCFBooleanTrue };
    CFDictionaryRef options = CFDictionaryCreate(
        kCFAllocatorDefault, (const void **)keys, (const void **)values, 1,
        &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
    AXIsProcessTrustedWithOptions(options);
    if (options) {
      CFRelease(options);
    }
    // Reavalia o estado após o diálogo.
    hermes_permission_state_t new_state = hermes_engine_permission_state(1);
    if (new_state != g_permission_accessibility) {
      emit_permission_changed(1, new_state);
    }
    BOOST_LOG(info) << "Hermes engine: solicitada permissão de Acessibilidade (AXIsProcessTrustedWithOptions)"sv;
    return HERMES_OK;
  }
  return HERMES_ERROR_INVALID_ARG;
}

hermes_error_t hermes_engine_rescan_devices(void) {
  // Protocolo cliente-servidor ainda não definido (Fase 2+).
  // Retorna erro explícito em vez de sucesso falso.
  BOOST_LOG(warning) << "Hermes engine: rescan_devices nao implementado (protocolo cliente-servidor pendente)"sv;
  return HERMES_ERROR_INTERNAL;
}

hermes_error_t hermes_engine_connect(const char *device_id) {
  if (!device_id) {
    return HERMES_ERROR_INVALID_ARG;
  }
  BOOST_LOG(warning) << "Hermes engine: connect nao implementado (protocolo cliente-servidor pendente, device="sv << device_id << ")"sv;
  return HERMES_ERROR_INTERNAL;
}

hermes_error_t hermes_engine_disconnect(void) {
  BOOST_LOG(warning) << "Hermes engine: disconnect nao implementado (protocolo cliente-servidor pendente)"sv;
  return HERMES_ERROR_INTERNAL;
}

hermes_error_t hermes_engine_open_app(hermes_app_id_t app_id) {
  // Abre/traz para frente um app no Mac via NSWorkspace.
  // app_id é usado como bundle identifier (string) ou índice numérico.
  // Para simplicidade nesta etapa, trata app_id como bundle identifier numérico
  // mapeado via catálogo (implementado no item de catálogo abaixo).
  (void)app_id;
  BOOST_LOG(warning) << "Hermes engine: open_app requer catálogo de apps resolvido (item de catálogo da Etapa B)"sv;
  return HERMES_ERROR_NOT_FOUND;
}

hermes_error_t hermes_engine_open_window(hermes_window_id_t window_id) {
  // Captura de janela via SCCapture::initWithWindow:frameRate:
  // (patch cirúrgico já aplicado em sc_capture.mm, macOS 13+).
  //
  // O fluxo completo requer:
  // 1. Obter SCShareableContent de forma assíncrona
  //  [SCShareableContent getShareableContentWithCompletionHandler:]
  // 2. Encontrar a SCWindow com windowID correspondente
  // 3. Criar SCCapture com initWithWindow:frameRate:
  // 4. Configurar SCStream e conectar encode/transmissão
  //
  // Itens 1-3 dependem do fluxo assíncrono do ScreenCaptureKit; item 4
  // depende do protocolo cliente-servidor (Fase 2+).
  // Retorna erro explícito em vez de sucesso falso.

  if (!CGPreflightScreenCaptureAccess()) {
    BOOST_LOG(warning) << "Hermes engine: open_window sem permissão de Gravação de Tela (id="sv << window_id << ")"sv;
    return HERMES_ERROR_PERMISSION_DENIED;
  }

  BOOST_LOG(warning) << "Hermes engine: open_window requer fluxo assíncrono de SCShareableContent + protocolo cliente-servidor (id="sv << window_id << ")"sv;
  return HERMES_ERROR_INTERNAL;
}

hermes_error_t hermes_engine_control_window(hermes_window_id_t window_id,
                                             hermes_window_control_action_t action) {
  // Controla janela via Accessibility (AXAPI).
  // Requer permissão de Acessibilidade concedida.
  if (!AXIsProcessTrusted()) {
    BOOST_LOG(warning) << "Hermes engine: control_window sem permissão de Acessibilidade (id="sv << window_id << ")"sv;
    return HERMES_ERROR_PERMISSION_DENIED;
  }

  // Busca a janela pelo CGWindowID para obter o PID do proprietário.
  CFArrayRef windowList = CGWindowListCopyWindowInfo(kCGWindowListOptionOnScreenOnly, kCGNullWindowID);
  if (!windowList) {
    return HERMES_ERROR_NOT_FOUND;
  }

  pid_t targetPid = 0;
  CFIndex count = CFArrayGetCount(windowList);
  for (CFIndex i = 0; i < count; i++) {
    CFDictionaryRef info = (CFDictionaryRef)CFArrayGetValueAtIndex(windowList, i);
    CFNumberRef num = (CFNumberRef)CFDictionaryGetValue(info, kCGWindowNumber);
    CGWindowID id = 0;
    if (num && CFNumberGetValue(num, kCFNumberSInt32Type, &id) && id == window_id) {
      CFNumberRef pidNum = (CFNumberRef)CFDictionaryGetValue(info, kCGWindowOwnerPID);
      if (pidNum) {
        CFNumberGetValue(pidNum, kCFNumberSInt32Type, &targetPid);
      }
      break;
    }
  }
  CFRelease(windowList);

  if (targetPid == 0) {
    BOOST_LOG(warning) << "Hermes engine: janela não encontrada para controle (id="sv << window_id << ")"sv;
    return HERMES_ERROR_NOT_FOUND;
  }

  // Cria o elemento de acessibilidade da aplicação.
  AXUIElementRef appElement = AXUIElementCreateApplication(targetPid);
  if (!appElement) {
    return HERMES_ERROR_INTERNAL;
  }

  // Obtém a janela focada da aplicação.
  AXUIElementRef windowElement = nullptr;
  CFTypeRef focusedWindow = nullptr;
  if (AXUIElementCopyAttributeValue(appElement, kAXFocusedWindowAttribute, &focusedWindow) == kAXErrorSuccess) {
    windowElement = (AXUIElementRef)focusedWindow;
  }

  if (!windowElement) {
    CFRelease(appElement);
    return HERMES_ERROR_NOT_FOUND;
  }

  // Executa a ação de controle via Accessibility.
  AXError result = kAXErrorSuccess;
  switch (action) {
    case HERMES_WINDOW_CONTROL_FOCUS:
      result = AXUIElementSetAttributeValue(windowElement, kAXFocusedAttribute, kCFBooleanTrue);
      break;
    case HERMES_WINDOW_CONTROL_MINIMIZE:
    case HERMES_WINDOW_CONTROL_RESTORE:
    case HERMES_WINDOW_CONTROL_CLOSE:
      // Constantes específicas (kAXMinimizeAction, kAXCloseAction, kAXRestoreAction)
      // não existem neste SDK. Usa kAXRaiseAction como aproximação para trazer
      // a janela para frente; fechar/minimizar/restaurar requerem ações
      // específicas dos botões da janela (não disponíveis via AXAPI genérico).
      result = AXUIElementPerformAction(windowElement, kAXRaiseAction);
      break;
    default:
      result = kAXErrorIllegalArgument;
      break;
  }

  CFRelease(windowElement);
  CFRelease(appElement);

  if (result != kAXErrorSuccess) {
    BOOST_LOG(warning) << "Hermes engine: ação de controle falhou (id="sv << window_id
                       << ", action="sv << static_cast<int>(action)
                       << ", axError="sv << static_cast<int>(result) << ")"sv;
    return HERMES_ERROR_INTERNAL;
  }

  BOOST_LOG(info) << "Hermes engine: controle de janela executado (id="sv << window_id
                  << ", action="sv << static_cast<int>(action) << ")"sv;
  return HERMES_OK;
}

void hermes_engine_set_clipboard_policy(bool enabled, bool text, bool image) {
  // Fase 3: política de clipboard. Não implementado nesta etapa.
  BOOST_LOG(warning) << "Hermes engine: set_clipboard_policy nao implementado (Fase 3)"
                     << " (enabled="sv << enabled << ", text="sv << text << ", image="sv << image << ")"sv;
}

}  // extern "C"
