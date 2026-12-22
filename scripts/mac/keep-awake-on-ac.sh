#!/bin/bash
# Mantém o Mac acordado com a tampa fechada SOMENTE enquanto estiver ligado à energia.
#
# Por que não basta `caffeinate -s`: ele impede o sono ocioso, mas o fechamento da
# tampa (clamshell sleep) só é bloqueado por `pmset disablesleep 1`. Esse ajuste é
# system-wide e ignora -c/-b, então este script alterna o valor conforme a fonte de
# energia (`pmset -g batt`) e é chamado periodicamente pelo LaunchDaemon
# com.theroverse.hermes.keepawake. Também funciona rodando à mão com sudo.
#
# Idempotente: só chama `pmset` quando o estado atual difere do desejado.
set -euo pipefail

# HERMES_PMSET existe só para testes locais com um pmset falso; o daemon usa o real.
PMSET="${HERMES_PMSET:-/usr/bin/pmset}"
LOG_FILE="${HERMES_KEEP_AWAKE_LOG:-/Library/Logs/hermes-keepawake.log}"
MAX_LOG_BYTES=$((200 * 1024))
DRY_RUN="${HERMES_KEEP_AWAKE_DRY_RUN:-0}"

log() {
  local line
  line="$(date '+%Y-%m-%d %H:%M:%S') [keep-awake] $*"
  if [ "$DRY_RUN" = "1" ]; then
    printf '%s\n' "$line"
    return 0
  fi
  # Rotaciona de forma simples para o log não crescer sem limite.
  if [ -f "$LOG_FILE" ]; then
    local size
    size="$(stat -f%z "$LOG_FILE" 2>/dev/null || echo 0)"
    if [ "$size" -gt "$MAX_LOG_BYTES" ]; then
      tail -n 200 "$LOG_FILE" > "${LOG_FILE}.tmp" 2>/dev/null && mv "${LOG_FILE}.tmp" "$LOG_FILE" || true
    fi
  fi
  printf '%s\n' "$line" >> "$LOG_FILE" 2>/dev/null || true
}

# `pmset -g batt` imprime "Now drawing from 'AC Power'" ou "'Battery Power'".
is_on_ac_power() {
  "$PMSET" -g batt | head -n 1 | grep -q "AC Power"
}

# Em algumas versões do macOS a linha "SleepDisabled" só aparece quando o valor é 1.
read_sleep_disabled() {
  local value
  value="$("$PMSET" -g | awk '/SleepDisabled/ {print $2; exit}')"
  printf '%s' "${value:-0}"
}

apply_sleep_disabled() {
  local desired="$1"
  if [ "$DRY_RUN" = "1" ]; then
    log "dry-run: aplicaria 'pmset -a disablesleep ${desired}'"
    return 0
  fi
  "$PMSET" -a disablesleep "$desired"
}

main() {
  if [ "$DRY_RUN" != "1" ] && [ -z "${HERMES_PMSET:-}" ] && [ "$(id -u)" -ne 0 ]; then
    printf 'precisa de root: rode com sudo (ou use HERMES_KEEP_AWAKE_DRY_RUN=1 para simular)\n' >&2
    exit 1
  fi

  local source_label desired current
  if is_on_ac_power; then
    source_label="AC Power"
    desired="1"
  else
    source_label="Battery Power"
    desired="0"
  fi

  current="$(read_sleep_disabled)"
  if [ "$current" = "$desired" ]; then
    return 0
  fi

  if apply_sleep_disabled "$desired"; then
    log "fonte=${source_label}: SleepDisabled ${current} -> ${desired}"
  else
    log "ERRO: não foi possível aplicar 'pmset -a disablesleep ${desired}' (fonte=${source_label})"
    exit 1
  fi
}

main "$@"
