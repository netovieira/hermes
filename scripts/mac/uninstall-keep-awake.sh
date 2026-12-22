#!/bin/bash
# Remove o LaunchDaemon do Hermes e devolve o sono normal com a tampa fechada.
#
# Uso: sudo bash scripts/mac/uninstall-keep-awake.sh
set -euo pipefail

LABEL="com.theroverse.hermes.keepawake"
PLIST_DST="/Library/LaunchDaemons/${LABEL}.plist"
INSTALL_DIR="/usr/local/libexec/hermes"
INSTALLED_SCRIPT="${INSTALL_DIR}/keep-awake-on-ac.sh"

if [ "$(id -u)" -ne 0 ]; then
  echo "Rode com sudo: sudo bash \"$0\"" >&2
  exit 1
fi

launchctl bootout "system/${LABEL}" 2>/dev/null || true
rm -f "$PLIST_DST" "$INSTALLED_SCRIPT"
rmdir "$INSTALL_DIR" 2>/dev/null || true

# Garante que o Mac volta a dormir com a tampa fechada imediatamente.
/usr/bin/pmset -a disablesleep 0

echo "Daemon removido: ${LABEL}"
if /usr/bin/pmset -g | grep -i SleepDisabled; then
  :
else
  echo "SleepDisabled 0 (sono normal restaurado)"
fi
