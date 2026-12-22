#!/bin/bash
# Dois diálogos ao mesmo tempo: NSAlert do app (modal do app, janela própria)
# e o prompt de senha do sistema (SecurityAgent). Valida a captura simultânea
# de diálogos independentes (uma SCStream por diálogo) e a priorização.
# Saída: out/risk-dialog-mixed/.
set -u

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
BIN="$ROOT/.build/release/hermes-spike0"
TARGET="$ROOT/.build/release/hermes-spike-target"
OUT="$ROOT/out/risk-dialog-mixed"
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

"$BIN" dialogs --pid "$TARGET_PID" --window "$WINDOW_ID" --seconds 14 --out-dir "$OUT" \
  > "$OUT/watch.log" 2>&1 &
WATCH_PID=$!

sleep 2
touch "$OUT/go"
sleep 1.5
/usr/bin/osascript -e 'do shell script "true" with administrator privileges' > "$OUT/osascript.log" 2>&1 &
OSA_PID=$!

sleep 6
kill "$OSA_PID" 2>/dev/null
wait "$OSA_PID" 2>/dev/null
sleep 0.5
if pgrep -x SecurityAgent >/dev/null 2>&1; then
  pkill -x SecurityAgent 2>/dev/null
fi

wait "$WATCH_PID"
echo "watch rc=$?" >> "$OUT/run.log"

sleep 0.5
kill "$TARGET_PID" 2>/dev/null
wait "$TARGET_PID" 2>/dev/null
kill "$CAFFEINATE_PID" 2>/dev/null
echo "done" >> "$OUT/run.log"
