#!/bin/bash
# Instala o LaunchDaemon do Hermes que mantém o Mac acordado com a tampa fechada
# enquanto estiver conectado à energia (e devolve o sono normal ao usar a bateria).
#
# Uso (pede a senha do administrador uma única vez):
#   sudo bash scripts/mac/install-keep-awake.sh
#
# Para remover:
#   sudo bash scripts/mac/uninstall-keep-awake.sh
set -euo pipefail

LABEL="com.theroverse.hermes.keepawake"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
SCRIPT_SRC="${SCRIPT_DIR}/keep-awake-on-ac.sh"
PLIST_SRC="${SCRIPT_DIR}/${LABEL}.plist"
INSTALL_DIR="/usr/local/libexec/hermes"
INSTALLED_SCRIPT="${INSTALL_DIR}/keep-awake-on-ac.sh"
PLIST_DST="/Library/LaunchDaemons/${LABEL}.plist"

if [ "$(id -u)" -ne 0 ]; then
  echo "Rode com sudo: sudo bash \"$0\"" >&2
  exit 1
fi

for required in "$SCRIPT_SRC" "$PLIST_SRC"; do
  if [ ! -f "$required" ]; then
    echo "arquivo não encontrado: $required" >&2
    exit 1
  fi
done

mkdir -p "$INSTALL_DIR"
cp "$SCRIPT_SRC" "$INSTALLED_SCRIPT"
chown root:wheel "$INSTALLED_SCRIPT"
chmod 755 "$INSTALLED_SCRIPT"

cp "$PLIST_SRC" "$PLIST_DST"
chown root:wheel "$PLIST_DST"
chmod 644 "$PLIST_DST"

# Recarrega o daemon para pegar a versão nova do script/plist.
launchctl bootout "system/${LABEL}" 2>/dev/null || true
launchctl enable "system/${LABEL}" 2>/dev/null || true
launchctl bootstrap system "$PLIST_DST"

# Aplica já, sem esperar o primeiro intervalo do daemon.
"$INSTALLED_SCRIPT" || true

echo
echo "Daemon instalado: ${LABEL}"
launchctl print "system/${LABEL}" >/dev/null 2>&1 && echo "  launchctl: carregado" || echo "  launchctl: NÃO carregado (verifique /Library/Logs/hermes-keepawake.err.log)"
if /usr/bin/pmset -g | grep -i SleepDisabled; then
  :
else
  echo "SleepDisabled 0 (linha ausente = sono normal; fica 1 quando estiver na energia)"
fi
echo "  fonte agora: $(/usr/bin/pmset -g batt | head -n 1)"
echo "  log: /Library/Logs/hermes-keepawake.log"
echo
echo "Trocar para bateria devolve o sono normal em até 30 s. Fechar a tampa na"
echo "energia mantém o Mac ligado (a tela apaga, o Hermes continua servindo)."
echo "Para reverter: sudo bash \"${SCRIPT_DIR}/uninstall-keep-awake.sh\""
