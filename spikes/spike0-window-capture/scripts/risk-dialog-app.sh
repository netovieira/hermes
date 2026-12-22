#!/bin/bash
# Diálogo modal do app (NSAlert, janela separada do mesmo PID): o watcher
# detecta a janela modal, captura a janela direto (ou o display inteiro com
# `--force-display`) e grava só o recorte do diálogo em pixels nativos.
# Saída: out/risk-dialog-app/ (ou HERMES_DIALOG_OUT=...).
set -u

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
BIN="$ROOT/.build/release/hermes-spike0"
TARGET="$ROOT/.build/release/hermes-spike-target"
OUT="${HERMES_DIALOG_OUT:-$ROOT/out/risk-dialog-app}"
rm -rf "$OUT"
mkdir -p "$OUT"

caffeinate -d -i -t 30 &
CAFFEINATE_PID=$!

"$TARGET" --windows 1 --only alert --trigger "$OUT/go" --status "$OUT/target-status.json" \
  --log "$OUT/target.log" > "$OUT/target.stdout" 2>&1 &
TARGET_PID=$!

for _ in $(seq 1 100); do
  [ -s "$OUT/target-status.json" ] && break
  sleep 0.1
done
if [ ! -s "$OUT/target-status.json" ]; then
  echo "alvo nao abriu janela" > "$OUT/run.log"
  kill "$TARGET_PID" "$CAFFEINATE_PID" 2>/dev/null
  exit 1
fi
WINDOW_ID=$(python3 - "$OUT/target-status.json" <<'PY'
import json, sys
print(json.load(open(sys.argv[1]))["windows"][0]["number"])
PY
)
echo "alvo: pid=$TARGET_PID janela=$WINDOW_ID" > "$OUT/run.log"

"$BIN" dialogs --pid "$TARGET_PID" --window "$WINDOW_ID" --seconds 12 --out-dir "$OUT" "$@" \
  > "$OUT/watch.log" 2>&1 &
WATCH_PID=$!

sleep 2
touch "$OUT/go"
wait "$WATCH_PID"
echo "watch rc=$?" >> "$OUT/run.log"

sleep 0.5
kill "$TARGET_PID" 2>/dev/null
wait "$TARGET_PID" 2>/dev/null
kill "$CAFFEINATE_PID" 2>/dev/null
echo "done" >> "$OUT/run.log"
