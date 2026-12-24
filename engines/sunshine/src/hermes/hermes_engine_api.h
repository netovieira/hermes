#pragma once

#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

/**
 * @brief Identificador de uma janela remota (mesmo conceito de WindowId da porta HermesEngine).
 */
typedef uint64_t hermes_window_id_t;

/**
 * @brief Identificador de um app instalado no Mac.
 */
typedef uint64_t hermes_app_id_t;

/**
 * @brief Identificador de uma sessão de controle.
 */
typedef uint64_t hermes_session_id_t;

/**
 * @brief Ações de controle de janela.
 */
typedef enum {
  HERMES_WINDOW_CONTROL_FOCUS = 0,
  HERMES_WINDOW_CONTROL_MINIMIZE = 1,
  HERMES_WINDOW_CONTROL_RESTORE = 2,
  HERMES_WINDOW_CONTROL_CLOSE = 3,
} hermes_window_control_action_t;

/**
 * @brief Estado de permissão do macOS reportado pelo motor.
 */
typedef enum {
  HERMES_PERMISSION_UNKNOWN = 0,
  HERMES_PERMISSION_DENIED = 1,
  HERMES_PERMISSION_GRANTED = 2,
} hermes_permission_state_t;

/**
 * @brief Descrição de uma janela capturável (catálogo).
 */
typedef struct {
  hermes_window_id_t id;
  char title[256];
  char app_name[256];
  char bundle_identifier[256];
  int32_t x;
  int32_t y;
  int32_t width;
  int32_t height;
  int32_t layer;
} hermes_window_desc_t;

/**
 * @brief Descrição de um app instalado no Mac.
 */
typedef struct {
  hermes_app_id_t id;
  char name[256];
  char bundle_identifier[256];
  bool running;
} hermes_app_desc_t;

/**
 * @brief Resultado de uma operação do motor.
 */
typedef enum {
  HERMES_OK = 0,
  HERMES_ERROR_INVALID_ARG = 1,
  HERMES_ERROR_NOT_CONNECTED = 2,
  HERMES_ERROR_PERMISSION_DENIED = 3,
  HERMES_ERROR_NOT_FOUND = 4,
  HERMES_ERROR_INTERNAL = 5,
} hermes_error_t;

/**
 * @brief Tipo de evento emitido pelo motor para a camada de controle.
 */
typedef enum {
  HERMES_EVENT_SESSION_STATE = 0,
  HERMES_EVENT_WINDOWS_LIST = 1,
  HERMES_EVENT_APPS_LIST = 2,
  HERMES_EVENT_WINDOW_STREAM_STARTED = 3,
  HERMES_EVENT_WINDOW_STREAM_STOPPED = 4,
  HERMES_EVENT_PERMISSION_CHANGED = 5,
} hermes_event_type_t;

/**
 * @brief Estado da sessão de controle.
 */
typedef enum {
  HERMES_SESSION_IDLE = 0,
  HERMES_SESSION_CONNECTING = 1,
  HERMES_SESSION_CONNECTED = 2,
  HERMES_SESSION_DEGRADED = 3,
  HERMES_SESSION_CLOSED = 4,
} hermes_session_state_t;

/**
 * @brief Payload do evento de estado de sessão.
 */
typedef struct {
  hermes_session_id_t id;
  hermes_session_state_t state;
  char device_name[256];
} hermes_event_session_t;

/**
 * @brief Payload do evento de lista de janelas.
 */
typedef struct {
  hermes_window_desc_t *windows;
  size_t count;
} hermes_event_windows_t;

/**
 * @brief Payload do evento de lista de apps.
 */
typedef struct {
  hermes_app_desc_t *apps;
  size_t count;
} hermes_event_apps_t;

/**
 * @brief Payload do evento de permissão alterada.
 */
typedef struct {
  int permission_key;  // 0=screenRecording, 1=accessibility
  hermes_permission_state_t state;
} hermes_event_permission_t;

/**
 * @brief União de payloads de evento.
 */
typedef union {
  hermes_event_session_t session;
  hermes_event_windows_t windows;
  hermes_event_apps_t apps;
  hermes_event_permission_t permission;
} hermes_event_payload_t;

/**
 * @brief Estrutura completa de um evento.
 */
typedef struct {
  hermes_event_type_t type;
  hermes_event_payload_t payload;
} hermes_event_t;

/**
 * @brief Callback de eventos do motor. Chamado a cada evento relevante.
 *
 * O chamador é responsável por copiar os dados do payload se precisar
 * reter além do escopo da chamada, pois as strings e arrays são válidas
 * apenas durante a duração do callback.
 */
typedef void (*hermes_event_callback_t)(const hermes_event_t *event, void *user_ctx);

/**
 * @brief Inicializa o motor Hermes (core do Sunshine vinculado estaticamente).
 *
 * Deve ser chamado antes de qualquer outra função. Retorna HERMES_OK em
 * caso de sucesso ou um código de erro em caso de falha.
 */
hermes_error_t hermes_engine_init(void);

/**
 * @brief Encerra o motor e libera todos os recursos.
 */
void hermes_engine_shutdown(void);

/**
 * @brief Registra o callback de eventos. Substitui qualquer callback anterior.
 */
void hermes_engine_set_event_callback(hermes_event_callback_t callback, void *user_ctx);

/**
 * @brief Solicita uma permissão do macOS (dispara o diálogo do sistema ou abre Ajustes).
 *
 * permission_key: 0 = Gravacao de Tela, 1 = Acessibilidade.
 * Retorna HERMES_OK quando a solicitação foi despachada (não significa que foi concedida;
 * o resultado chega via evento HERMES_EVENT_PERMISSION_CHANGED).
 */
hermes_error_t hermes_engine_request_permission(int permission_key);

/**
 * @brief Consulta o estado atual de uma permissão do macOS.
 */
hermes_permission_state_t hermes_engine_permission_state(int permission_key);

/**
 * @brief Reescaneia dispositivos (Macs com Hermes) na rede local.
 */
hermes_error_t hermes_engine_rescan_devices(void);

/**
 * @brief Conecta ao dispositivo especificado.
 *
 * device_id: identificador do dispositivo (formato definido pelo motor).
 * Retorna HERMES_OK quando a conexão foi estabelecida (o estado chega via evento).
 */
hermes_error_t hermes_engine_connect(const char *device_id);

/**
 * @brief Desconecta do dispositivo atual.
 */
hermes_error_t hermes_engine_disconnect(void);

/**
 * @brief Lista aplicativos instalados no Mac.
 *
 * apps: buffer preenchido pelo chamador (deve ser alocado antes).
 * count: entrada = capacidade do buffer, saída = número de apps preenchidos.
 * Retorna HERMES_OK se conseguiu listar, HERMES_ERROR_INTERNAL em caso de falha.
 */
hermes_error_t hermes_engine_list_apps(hermes_app_desc_t *apps, size_t *count);

/**
 * @brief Lista janelas abertas capturáveis no Mac.
 *
 * windows: buffer preenchido pelo chamador (deve ser alocado antes).
 * count: entrada = capacidade do buffer, saída = número de janelas preenchidas.
 * Retorna HERMES_OK se conseguiu listar, HERMES_ERROR_INTERNAL em caso de falha.
 */
hermes_error_t hermes_engine_list_windows(hermes_window_desc_t *windows, size_t *count);

/**
 * @brief Abre (ou traz para frente) um app no Mac, criando uma janela no catálogo.
 *
 * app_id: identificador do app (geralmente o bundle identifier).
 * Retorna HERMES_OK quando a solicitação foi despachada.
 */
hermes_error_t hermes_engine_open_app(hermes_app_id_t app_id);

/**
 * @brief Abre uma janela para transmissão (inicia captura e fluxo de vídeo).
 *
 * window_id: identificador da janela obtido via HERMES_EVENT_WINDOWS_LIST.
 * Retorna HERMES_OK quando o fluxo foi iniciado.
 */
hermes_error_t hermes_engine_open_window(hermes_window_id_t window_id);

/**
 * @brief Controla uma janela remota (focar, minimizar, restaurar, fechar).
 */
hermes_error_t hermes_engine_control_window(hermes_window_id_t window_id,
                                             hermes_window_control_action_t action);

/**
 * @brief Atualiza a política de clipboard (Fase 3). Não implementado na Fase 1/2.
 */
void hermes_engine_set_clipboard_policy(bool enabled, bool text, bool image);

#ifdef __cplusplus
}
#endif
