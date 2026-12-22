#!/bin/bash
# Valida o fallback "display inteiro + recorte no servidor" (`--force-display`):
# força a captura do display mesmo quando a janela do diálogo é shareable.
# Saída: out/risk-dialog-system-display/.
set -u

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
BIN="$ROOT/.build/release/hermes-spike0"
OUT="$ROOT/out/risk-dialog-system-display"
rm -rf "$OUT"
mkdir -p "$OUT"

caffeinate -d -i -t 30 &
CAFFEINATE_PID=$!

"$BIN" dialogs --seconds 14 --force-display --out-dir "$OUT" > "$OUT/watch.log" 2>&1 &
WATCH_PID=$!

sleep 2
/usr/bin/osascript -e 'do shell script "true" with administrator privileges' > "$OUT/osascript.log" 2>&1 &
OSA_PID=$!

sleep 9
kill "$OSA_PID" 2>/dev/null
wait "$OSA_PID" 2>/dev/null
sleep 1
if pgrep -x SecurityAgent >/dev/null 2>&1; then
  pkill -x SecurityAgent 2>/dev/null
fi

wait "$WATCH_PID"
echo "watch rc=$?" > "$OUT/run.log"
kill "$CAFFEINATE_PID" 2>/dev/null
echo "done" >> "$OUT/run.log"
