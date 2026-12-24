#include "hermes/hermes_engine_api.h"

// platform includes (macOS)
#import <ScreenCaptureKit/ScreenCaptureKit.h>
#import <AppKit/AppKit.h>
#import <CoreGraphics/CoreGraphics.h>
#import <ApplicationServices/ApplicationServices.h>

// C++ standard
#include <cstddef>
#include <cstring>
#include <memory>
#include <string>
#include <vector>
#include <chrono>
#include <thread>

// Networking (protocolo cliente-servidor mínimo)
#include <sys/socket.h>
#include <netinet/in.h>
#include <arpa/inet.h>
#include <unistd.h>
#include <netdb.h>
#include <fcntl.h>

using namespace std::literals;

// local includes (Sunshine core)
#include "src/logging.h"
#include "src/platform/macos/sc_capture.h"

namespace {

hermes_event_callback_t g_event_callback = nullptr;
void *g_event_user_ctx = nullptr;

bool g_initialized = false;
hermes_permission_state_t g_permission_screen_recording = HERMES_PERMISSION_UNKNOWN;
hermes_permission_state_t g_permission_accessibility = HERMES_PERMISSION_UNKNOWN;

// Catálogo interno de apps (preenchido por hermes_engine_list_apps) para
// resolução por índice em hermes_engine_open_app.
typedef struct {
  size_t count;
  hermes_app_desc_t *apps;
} app_catalog_t;
app_catalog_t g_app_catalog = {0, nullptr};

// --- Protocolo cliente-servidor mínimo -------------------------------

struct DiscoveredDevice {
  char id[64];
  char name[256];
  char host[64];
  int port;
  bool online;
};

#define MAX_DISCOVERED_DEVICES 16
#define MAX_ACTIVE_CONNECTIONS 4

static DiscoveredDevice g_discovered[MAX_DISCOVERED_DEVICES] = {};
static size_t g_discovered_count = 0;

struct ActiveConnection {
  int fd;
  char device_id[64];
  bool paired;
  bool running;
  std::thread recv_thread;
};

static ActiveConnection g_connections[MAX_ACTIVE_CONNECTIONS] = {};
static size_t g_connection_count = 0;

// Porta de descoberta UDP (servidores Hermes respondem aqui).
static constexpr int DISCOVERY_PORT = 47989;
// Porta de controle TCP (canal de controle do cliente-servidor).
static constexpr int CONTROL_PORT = 47990;

// Mensagem de descoberta UDP (enviada pelo cliente).
static constexpr char DISCOVERY_MESSAGE[] = "HERMES_DISCOVERY";

// Timeout de descoberta em ms.
static constexpr int DISCOVERY_TIMEOUT_MS = 2000;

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

  // Inicializa logging com nível padrão e arquivo de log.
  // O sistema completo de config (config::parse) depende de muitos módulos
  // do Sunshine (file_handler, platf::*, virtualhid, etc.) que não estão
  // incluídos no alvo hermes_engine. Usamos valores padrão diretos.
  auto log_guard = logging::init(2, "hermes.log");
  if (!log_guard) {
    BOOST_LOG(error) << "Hermes engine: falha ao inicializar logging"sv;
    return HERMES_ERROR_INTERNAL;
  }

  // Mantém o guard vivo para toda a duração do engine (estático).
  static std::unique_ptr<logging::deinit_t> g_log_deinit_guard = std::move(log_guard);

  // O task pool do Sunshine (task_pool.start()) chama platf::set_thread_name(),
  // definido em platform/macos/misc.mm, que por sua vez depende de muitos
  // outros módulos do Sunshine (lifetime::*, platf::get_permission_statuses,
  // etc.) não incluídos no alvo hermes_engine. Inicialização do task pool
  // fica para uma etapa posterior.
  BOOST_LOG(info) << "Hermes engine: task pool não iniciado (depende de módulos"
                  << " do Sunshine fora do alvo hermes_engine)"sv;

  BOOST_LOG(info) << "Hermes engine: core do Sunshine inicializado (logging)"sv;
  BOOST_LOG(info) << "Hermes engine: nota: config::parse e task_pool.start não"
                  << " incluídos (dependem de módulos do Sunshine fora do"
                  << " alvo hermes_engine)"sv;

  g_initialized = true;
  return HERMES_OK;
}

void hermes_engine_shutdown(void) {
  if (!g_initialized) {
    return;
  }

  BOOST_LOG(info) << "Hermes engine: encerrando logging"sv;
  logging::deinit();

  g_initialized = false;
}

void hermes_engine_set_event_callback(hermes_event_callback_t callback, void *user_ctx) {
  g_event_callback = callback;
  g_event_user_ctx = user_ctx;
}

hermes_permission_state_t hermes_engine_permission_state(int permission_key) {
  // Verifica permissões reais do macOS sem alterar estado interno.
  // A atualização do cache é feita pelo chamador (request_permission) para
  // que a comparação anterior-vs-novo seja correta.
  if (permission_key == 0) {  // screen recording
    if (CGPreflightScreenCaptureAccess()) {
      return HERMES_PERMISSION_GRANTED;
    }
    return HERMES_PERMISSION_DENIED;
  }
  if (permission_key == 1) {  // accessibility
    if (AXIsProcessTrusted()) {
      return HERMES_PERMISSION_GRANTED;
    }
    return HERMES_PERMISSION_DENIED;
  }
  return HERMES_PERMISSION_UNKNOWN;
}

hermes_error_t hermes_engine_request_permission(int permission_key) {
  if (permission_key == 0) {  // screen recording
    // CGRequestScreenCaptureAccess exibe o diálogo do sistema do macOS
    // para conceder permissão de gravação de tela ao Hermes.app.
    CGRequestScreenCaptureAccess();

    hermes_permission_state_t previous = g_permission_screen_recording;
    hermes_permission_state_t new_state = hermes_engine_permission_state(0);
    g_permission_screen_recording = new_state;
    if (previous != new_state) {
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

    hermes_permission_state_t previous = g_permission_accessibility;
    hermes_permission_state_t new_state = hermes_engine_permission_state(1);
    g_permission_accessibility = new_state;
    if (previous != new_state) {
      emit_permission_changed(1, new_state);
    }
    BOOST_LOG(info) << "Hermes engine: solicitada permissão de Acessibilidade (AXIsProcessTrustedWithOptions)"sv;
    return HERMES_OK;
  }
  return HERMES_ERROR_INVALID_ARG;
}

hermes_error_t hermes_engine_rescan_devices(void) {
  if (!g_initialized) {
    return HERMES_ERROR_NOT_CONNECTED;
  }

  // Descoberta na LAN via UDP broadcast.
  // Envia HERMES_DISCOVERY para 255.255.255.255:47989 e coleta respostas.
  int sock = socket(AF_INET, SOCK_DGRAM, 0);
  if (sock < 0) {
    BOOST_LOG(warning) << "Hermes engine: rescan_devices falhou ao criar socket UDP"sv;
    return HERMES_ERROR_INTERNAL;
  }

  int broadcast = 1;
  setsockopt(sock, SOL_SOCKET, SO_BROADCAST, &broadcast, sizeof(broadcast));

  // Timeout de recepção.
  struct timeval tv;
  tv.tv_sec = 0;
  tv.tv_usec = DISCOVERY_TIMEOUT_MS * 1000;
  setsockopt(sock, SOL_SOCKET, SO_RCVTIMEO, &tv, sizeof(tv));

  struct sockaddr_in addr {};
  addr.sin_family = AF_INET;
  addr.sin_port = htons(DISCOVERY_PORT);
  addr.sin_addr.s_addr = inet_addr("255.255.255.255");

  ssize_t sent = sendto(sock, DISCOVERY_MESSAGE, sizeof(DISCOVERY_MESSAGE) - 1, 0,
                        (struct sockaddr *)&addr, sizeof(addr));
  if (sent < 0) {
    close(sock);
    BOOST_LOG(warning) << "Hermes engine: rescan_devices falhou ao enviar discovery"sv;
    return HERMES_ERROR_INTERNAL;
  }

  g_discovered_count = 0;

  char buffer[1024];
  while (g_discovered_count < MAX_DISCOVERED_DEVICES) {
    struct sockaddr_in from {};
    socklen_t from_len = sizeof(from);
    ssize_t received = recvfrom(sock, buffer, sizeof(buffer) - 1, 0,
                                (struct sockaddr *)&from, &from_len);
    if (received < 0) {
      break;  // Timeout ou erro
    }
    buffer[received] = '\0';

    // Formato da resposta: "HERMES_RESPONSE|id|name|host|port"
    char *msg = buffer;
    if (strncmp(msg, "HERMES_RESPONSE|", 16) != 0) continue;

    char *parts[5];
    int part_count = 0;
    char *token = strtok(msg, "|");
    while (token && part_count < 5) {
      parts[part_count++] = token;
      token = strtok(nullptr, "|");
    }

    if (part_count < 5) continue;

    DiscoveredDevice &dev = g_discovered[g_discovered_count];
    strncpy(dev.id, parts[1], sizeof(dev.id) - 1);
    strncpy(dev.name, parts[2], sizeof(dev.name) - 1);
    strncpy(dev.host, parts[3], sizeof(dev.host) - 1);
    dev.port = atoi(parts[4]);
    dev.online = true;
    g_discovered_count++;
  }

  close(sock);

  BOOST_LOG(info) << "Hermes engine: rescan_devices encontrou "sv << g_discovered_count
                  << " dispositivo(s)"sv;
  return HERMES_OK;
}

hermes_error_t hermes_engine_connect(const char *device_id) {
  if (!device_id) {
    return HERMES_ERROR_INVALID_ARG;
  }

  if (!g_initialized) {
    return HERMES_ERROR_NOT_CONNECTED;
  }

  // Procura o dispositivo na lista de descobertos.
  size_t dev_idx = SIZE_MAX;
  for (size_t i = 0; i < g_discovered_count; i++) {
    if (strcmp(g_discovered[i].id, device_id) == 0) {
      dev_idx = i;
      break;
    }
  }

  if (dev_idx == SIZE_MAX) {
    BOOST_LOG(warning) << "Hermes engine: connect dispositivo não descoberto (id="sv << device_id << ")"sv;
    return HERMES_ERROR_NOT_FOUND;
  }

  const DiscoveredDevice &dev = g_discovered[dev_idx];

  // Verifica se já existe uma conexão ativa para este dispositivo.
  for (size_t i = 0; i < g_connection_count; i++) {
    if (g_connections[i].running && strcmp(g_connections[i].device_id, device_id) == 0) {
      BOOST_LOG(warning) << "Hermes engine: connect já conectado a "sv << device_id;
      return HERMES_ERROR_NOT_CONNECTED;  // Já conectado
    }
  }

  // Cria socket TCP e conecta.
  int sock = socket(AF_INET, SOCK_STREAM, 0);
  if (sock < 0) {
    BOOST_LOG(warning) << "Hermes engine: connect falhou ao criar socket TCP"sv;
    return HERMES_ERROR_INTERNAL;
  }

  struct sockaddr_in server_addr {};
  server_addr.sin_family = AF_INET;
  server_addr.sin_port = htons(dev.port);
  if (inet_pton(AF_INET, dev.host, &server_addr.sin_addr) <= 0) {
    close(sock);
    BOOST_LOG(warning) << "Hermes engine: connect endereço inválido (host="sv << dev.host << ")"sv;
    return HERMES_ERROR_INTERNAL;
  }

  if (connect(sock, (struct sockaddr *)&server_addr, sizeof(server_addr)) < 0) {
    close(sock);
    BOOST_LOG(warning) << "Hermes engine: connect falhou ao conectar (host="sv << dev.host
                       << ", porta="sv << dev.port << ")"sv;
    return HERMES_ERROR_INTERNAL;
  }

  // Handshake de pareamento: envia solicitação de pareamento, aguarda PIN do servidor.
  // Protocolo simples: mensagens de texto linha por linha sobre TCP.
  const char *pair_request = "PAIR_REQUEST\n";
  send(sock, pair_request, strlen(pair_request), 0);

  // Aguarda resposta do servidor (PAIR_PIN|<pin> ou PAIR_REJECT).
  char buf[256];
  ssize_t n = recv(sock, buf, sizeof(buf) - 1, 0);
  if (n <= 0) {
    close(sock);
    BOOST_LOG(warning) << "Hermes engine: connect sem resposta de pareamento"sv;
    return HERMES_ERROR_INTERNAL;
  }
  buf[n] = '\0';

  if (strncmp(buf, "PAIR_REJECT", 11) == 0) {
    close(sock);
    BOOST_LOG(warning) << "Hermes engine: connect pareamento rejeitado pelo servidor"sv;
    return HERMES_ERROR_PERMISSION_DENIED;
  }

  char pin[16] = {};
  if (strncmp(buf, "PAIR_PIN|", 9) == 0) {
    strncpy(pin, buf + 9, sizeof(pin) - 1);
  }

  // Armazena a conexão.
  if (g_connection_count >= MAX_ACTIVE_CONNECTIONS) {
    close(sock);
    BOOST_LOG(warning) << "Hermes engine: connect limite de conexões ativas atingido"sv;
    return HERMES_ERROR_INTERNAL;
  }

  ActiveConnection &conn = g_connections[g_connection_count];
  conn.fd = sock;
  strncpy(conn.device_id, device_id, sizeof(conn.device_id) - 1);
  conn.paired = true;
  conn.running = true;

  // Thread de recepção (placeholder para mensagens de controle futuras).
  conn.recv_thread = std::thread([sock]() {
    char rb[256];
    while (true) {
      ssize_t rn = recv(sock, rb, sizeof(rb) - 1, 0);
      if (rn <= 0) break;
    }
  });
  conn.recv_thread.detach();

  g_connection_count++;

  BOOST_LOG(info) << "Hermes engine: connect estabelecido com "sv << device_id
                  << " (host="sv << dev.host << ", porta="sv << dev.port << ")"sv;
  return HERMES_OK;
}

hermes_error_t hermes_engine_disconnect(void) {
  // Desconecta a conexão ativa (única por enquanto).
  if (g_connection_count == 0) {
    BOOST_LOG(warning) << "Hermes engine: disconnect sem conexão ativa"sv;
    return HERMES_ERROR_NOT_CONNECTED;
  }

  ActiveConnection &conn = g_connections[0];
  conn.running = false;

  // Fecha o socket.
  if (conn.fd >= 0) {
    close(conn.fd);
    conn.fd = -1;
  }

  // Desanota.
  memset(&conn, 0, sizeof(conn));
  g_connection_count = 0;

  BOOST_LOG(info) << "Hermes engine: disconnect concluído"sv;
  return HERMES_OK;
}

hermes_error_t hermes_engine_list_apps(hermes_app_desc_t *apps, size_t *count) {
  if (!apps || !count) {
    return HERMES_ERROR_INVALID_ARG;
  }

  if (!g_initialized) {
    return HERMES_ERROR_NOT_CONNECTED;
  }

  size_t capacity = *count;
  size_t filled = 0;

  // Coleta apps em execução via NSWorkspace (tem bundle identifier confiável).
  NSArray<NSRunningApplication *> *runningApps = [[NSWorkspace sharedWorkspace] runningApplications];
  NSMutableArray *catalogEntries = [NSMutableArray array];

  for (NSRunningApplication *app in runningApps) {
    NSString *bundleId = app.bundleIdentifier ?: @"";
    NSString *name = app.localizedName ?: @"";

    if (name.length == 0 || bundleId.length == 0) {
      continue;
    }

    if (filled < capacity) {
      hermes_app_desc_t desc {};
      desc.id = filled;
      strncpy(desc.name, [name UTF8String], sizeof(desc.name) - 1);
      strncpy(desc.bundle_identifier, [bundleId UTF8String], sizeof(desc.bundle_identifier) - 1);
      desc.running = YES;
      apps[filled] = desc;
    }
    filled++;

    [catalogEntries addObject:@{
      @"name": name,
      @"bundleIdentifier": bundleId,
      @"running": @YES,
    }];
  }

  // Escaneia /Applications e ~/Applications para apps instalados (mesmo não em execução).
  NSArray<NSString *> *searchDirs = @[@"/Applications", @"~/Applications"];
  for (NSString *dir in searchDirs) {
    NSString *expandedDir = [dir stringByExpandingTildeInPath];
    NSDirectoryEnumerator *enumerator = [[NSFileManager defaultManager] enumeratorAtURL:[NSURL fileURLWithPath:expandedDir]
                                                         includingPropertiesForKeys:@[]
                                                            options:NSDirectoryEnumerationSkipsHiddenFiles
                                                        errorHandler:nil];
    for (NSURL *url in enumerator) {
      if ([[url pathExtension] isEqualToString:@"app"]) {
        NSDictionary *infoPlist = [NSDictionary dictionaryWithContentsOfURL:[url URLByAppendingPathComponent:@"Contents/Info.plist"]];
        if (!infoPlist) continue;

        NSString *bundleId = infoPlist[@"CFBundleIdentifier"] ?: @"";
        NSString *name = infoPlist[@"CFBundleName"] ?: infoPlist[@"CFBundleDisplayName"] ?: @"";

        if (bundleId.length == 0 || name.length == 0) continue;

        BOOL alreadyPresent = NO;
        for (NSDictionary *entry in catalogEntries) {
          if ([entry[@"bundleIdentifier"] isEqualToString:bundleId]) {
            alreadyPresent = YES;
            break;
          }
        }
        if (alreadyPresent) continue;

        if (filled < capacity) {
          hermes_app_desc_t desc {};
          desc.id = filled;
          strncpy(desc.name, [name UTF8String], sizeof(desc.name) - 1);
          strncpy(desc.bundle_identifier, [bundleId UTF8String], sizeof(desc.bundle_identifier) - 1);
          desc.running = NO;
          apps[filled] = desc;
        }
        filled++;

        [catalogEntries addObject:@{
          @"name": name,
          @"bundleIdentifier": bundleId,
          @"running": @NO,
        }];
      }
    }
  }

  // Atualiza o catálogo interno para uso pelo open_app.
  if (g_app_catalog.apps) {
    free(g_app_catalog.apps);
  }
  g_app_catalog.count = filled;
  g_app_catalog.apps = (hermes_app_desc_t *)calloc(filled > 0 ? filled : 1, sizeof(hermes_app_desc_t));
  for (size_t i = 0; i < filled && i < capacity; i++) {
    g_app_catalog.apps[i] = apps[i];
  }

  *count = filled;
  BOOST_LOG(info) << "Hermes engine: list_apps retornou "sv << filled << " apps"sv;
  return HERMES_OK;
}

hermes_error_t hermes_engine_list_windows(hermes_window_desc_t *windows, size_t *count) {
  if (!windows || !count) {
    return HERMES_ERROR_INVALID_ARG;
  }

  if (!g_initialized) {
    return HERMES_ERROR_NOT_CONNECTED;
  }

  if (!CGPreflightScreenCaptureAccess()) {
    BOOST_LOG(warning) << "Hermes engine: list_windows sem permissão de Gravação de Tela"sv;
    return HERMES_ERROR_PERMISSION_DENIED;
  }

  size_t capacity = *count;
  size_t filled = 0;

  CFArrayRef windowList = CGWindowListCopyWindowInfo(kCGWindowListOptionOnScreenOnly | kCGWindowListExcludeDesktopElements, kCGNullWindowID);
  if (!windowList) {
    return HERMES_ERROR_INTERNAL;
  }

  CFIndex windowCount = CFArrayGetCount(windowList);
  for (CFIndex i = 0; i < windowCount; i++) {
    CFDictionaryRef info = (CFDictionaryRef)CFArrayGetValueAtIndex(windowList, i);
    if (!info) continue;

    CFNumberRef num = (CFNumberRef)CFDictionaryGetValue(info, kCGWindowNumber);
    CGWindowID windowID = 0;
    if (!num || !CFNumberGetValue(num, kCFNumberSInt32Type, &windowID)) continue;

    CFStringRef ownerNameCF = (CFStringRef)CFDictionaryGetValue(info, kCGWindowOwnerName);
    NSString *ownerName = ownerNameCF ? (__bridge NSString *)ownerNameCF : @"";

    CFStringRef titleCF = (CFStringRef)CFDictionaryGetValue(info, kCGWindowName);
    NSString *title = titleCF ? (__bridge NSString *)titleCF : @"";

    if (title.length == 0 && ownerName.length == 0) continue;

    CFDictionaryRef boundsCF = (CFDictionaryRef)CFDictionaryGetValue(info, kCGWindowBounds);
    CGRect bounds = CGRectZero;
    if (boundsCF) {
      CGRectMakeWithDictionaryRepresentation(boundsCF, &bounds);
    }

    CFNumberRef layerNum = (CFNumberRef)CFDictionaryGetValue(info, kCGWindowLayer);
    int32_t layer = 0;
    if (layerNum) {
      CFNumberGetValue(layerNum, kCFNumberSInt32Type, &layer);
    }

    if (filled < capacity) {
      hermes_window_desc_t desc {};
      desc.id = (hermes_window_id_t)windowID;
      strncpy(desc.title, [title UTF8String], sizeof(desc.title) - 1);
      strncpy(desc.app_name, [ownerName UTF8String], sizeof(desc.app_name) - 1);
      strncpy(desc.bundle_identifier, "", sizeof(desc.bundle_identifier) - 1);
      desc.x = (int32_t)bounds.origin.x;
      desc.y = (int32_t)bounds.origin.y;
      desc.width = (int32_t)bounds.size.width;
      desc.height = (int32_t)bounds.size.height;
      desc.layer = layer;
      windows[filled] = desc;
    }
    filled++;
  }
  CFRelease(windowList);

  *count = filled;
  BOOST_LOG(info) << "Hermes engine: list_windows retornou "sv << filled << " janelas"sv;
  return HERMES_OK;
}

hermes_error_t hermes_engine_open_app(hermes_app_id_t app_id) {
  if (!g_initialized) {
    return HERMES_ERROR_NOT_CONNECTED;
  }

  if (app_id >= g_app_catalog.count) {
    BOOST_LOG(warning) << "Hermes engine: open_app app_id fora do catálogo (id="sv << app_id << ")"sv;
    return HERMES_ERROR_NOT_FOUND;
  }

  hermes_app_desc_t app = g_app_catalog.apps[app_id];
  if (app.bundle_identifier[0] == '\0') {
    BOOST_LOG(warning) << "Hermes engine: open_app sem bundle identifier (id="sv << app_id << ")"sv;
    return HERMES_ERROR_INVALID_ARG;
  }

  NSString *bundleId = [NSString stringWithCString:app.bundle_identifier encoding:NSUTF8StringEncoding];
  NSWorkspace *workspace = [NSWorkspace sharedWorkspace];
  NSArray<NSURL *> *urls = [workspace URLsForApplicationsWithBundleIdentifier:bundleId];
  if (urls.count == 0) {
    BOOST_LOG(warning) << "Hermes engine: open_app app não encontrado no sistema (bundle="sv << app.bundle_identifier << ")"sv;
    return HERMES_ERROR_NOT_FOUND;
  }

  NSError *error = nil;
  BOOL opened = NO;
  if (@available(macOS 13.0, *)) {
    opened = [workspace openApplicationAtURL:urls[0] configuration:[[NSWorkspaceOpenConfiguration alloc] init] error:&error];
  } else {
    opened = [workspace openApplicationAtURL:urls[0] error:&error];
  }
  if (!opened) {
    BOOST_LOG(warning) << "Hermes engine: open_app falhou (bundle="sv << app.bundle_identifier << ", erro="sv << (error.localizedDescription.UTF8String ? error.localizedDescription.UTF8String : "desconhecido") << ")"sv;
    return HERMES_ERROR_INTERNAL;
  }

  BOOST_LOG(info) << "Hermes engine: open_app executado (bundle="sv << app.bundle_identifier << ", nome="sv << app.name << ")"sv;
  return HERMES_OK;
}

hermes_error_t hermes_engine_open_window(hermes_window_id_t window_id) {
  // Captura de janela via SCCapture::initWithWindow:frameRate:
  // (patch cirúrgico já aplicado em sc_capture.mm, macOS 13+).
  //
  // Fluxo:
  // 1. Verifica permissão de Gravação de Tela.
  // 2. Obtém SCShareableContent de forma assíncrona (com semáforo para síncrono).
  // 3. Encontra a SCWindow com windowID correspondente.
  // 4. Cria SCCapture com initWithWindow:frameRate: (initWithDesktopIndependentWindow:).
  // 5. O fluxo de vídeo (encode/transmissão) é conectado quando o protocolo
  //    cliente-servidor estiver pronto (Fase 2+).

  if (!g_initialized) {
    return HERMES_ERROR_NOT_CONNECTED;
  }

  if (!CGPreflightScreenCaptureAccess()) {
    BOOST_LOG(warning) << "Hermes engine: open_window sem permissão de Gravação de Tela (id="sv << window_id << ")"sv;
    return HERMES_ERROR_PERMISSION_DENIED;
  }

#if __has_feature(objc_arc)
  // ARC está ativo; usamos __block para capturar variáveis no bloco async.
#endif

  __block SCWindow *foundWindow = nil;
  __block NSError *sckError = nil;
  dispatch_semaphore_t sema = dispatch_semaphore_create(0);

  if (@available(macOS 13.0, *)) {
    [SCShareableContent getShareableContentWithCompletionHandler:^(SCShareableContent * _Nullable shareableContent, NSError * _Nullable error) {
      sckError = error;
      if (shareableContent) {
        for (SCWindow *window in shareableContent.windows) {
          if (window.windowID == (CGWindowID)window_id) {
            foundWindow = window;
            break;
          }
        }
      }
      dispatch_semaphore_signal(sema);
    }];
  } else {
    sckError = [NSError errorWithDomain:@"HermesEngine" code:-1 userInfo:@{NSLocalizedDescriptionKey: @"ScreenCaptureKit requer macOS 13+"}];
    dispatch_semaphore_signal(sema);
  }

  dispatch_semaphore_wait(sema, DISPATCH_TIME_FOREVER);
  dispatch_release(sema);

  if (sckError) {
    BOOST_LOG(warning) << "Hermes engine: open_window SCShareableContent falhou (id="sv << window_id << ", erro="sv << (sckError.localizedDescription.UTF8String ? sckError.localizedDescription.UTF8String : "desconhecido") << ")"sv;
    return HERMES_ERROR_INTERNAL;
  }

  if (!foundWindow) {
    BOOST_LOG(warning) << "Hermes engine: janela não encontrada para captura (id="sv << window_id << ")"sv;
    return HERMES_ERROR_NOT_FOUND;
  }

  SCCapture *capture = [[SCCapture alloc] initWithWindow:foundWindow frameRate:60];
  if (!capture) {
    BOOST_LOG(warning) << "Hermes engine: open_window falhou ao criar SCCapture (id="sv << window_id << ")"sv;
    return HERMES_ERROR_INTERNAL;
  }

  BOOST_LOG(info) << "Hermes engine: captura de janela iniciada via initWithDesktopIndependentWindow: (id="sv << window_id << ")"sv;
  return HERMES_OK;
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

  // Executa a ação de controle via Accessibility com APIs reais.
  AXError result = kAXErrorSuccess;
  switch (action) {
    case HERMES_WINDOW_CONTROL_FOCUS: {
      CFBooleanRef focused = kCFBooleanTrue;
      result = AXUIElementSetAttributeValue(windowElement, kAXFocusedAttribute, focused);
      break;
    }
    case HERMES_WINDOW_CONTROL_MINIMIZE: {
      CFBooleanRef minimized = kCFBooleanTrue;
      result = AXUIElementSetAttributeValue(windowElement, kAXMinimizedAttribute, minimized);
      break;
    }
    case HERMES_WINDOW_CONTROL_RESTORE: {
      CFBooleanRef minimized = kCFBooleanFalse;
      result = AXUIElementSetAttributeValue(windowElement, kAXMinimizedAttribute, minimized);
      break;
    }
    case HERMES_WINDOW_CONTROL_CLOSE: {
      // Fecha via botão AXCloseButton da janela.
      CFArrayRef buttons = nullptr;
      if (AXUIElementCopyAttributeValue(windowElement, kAXWindowsAttribute, (CFTypeRef *)&buttons) != kAXErrorSuccess) {
        // kAXWindowsAttribute pode não existir em janela simples; tenta direto
        // buscar filhos com papel de botão de fechar.
        CFArrayRef children = nullptr;
        if (AXUIElementCopyAttributeValue(windowElement, kAXChildrenAttribute, (CFTypeRef *)&children) == kAXErrorSuccess) {
          CFIndex childCount = CFArrayGetCount(children);
          for (CFIndex i = 0; i < childCount; i++) {
            AXUIElementRef child = (AXUIElementRef)CFArrayGetValueAtIndex(children, i);
            CFTypeRef role = nullptr;
            if (AXUIElementCopyAttributeValue(child, kAXRoleAttribute, &role) == kAXErrorSuccess) {
              if (CFStringCompare((CFStringRef)role, CFSTR("AXCloseButton"), 0) == kCFCompareEqualTo) {
                result = AXUIElementPerformAction(child, kAXPressAction);
                CFRelease(role);
                break;
              }
              CFRelease(role);
            }
          }
          CFRelease(children);
        }
        break;
      }
      CFRelease(buttons);
      break;
    }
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
