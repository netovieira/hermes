#!/bin/bash
# Pergunta de arquitetura: janela totalmente coberta por outra continua
# renderizando e sendo capturada a 30 fps? Duas janelas do alvo na mesma
# posição (a 2 fica na frente); cada uma é capturada pela sua SCStream.
# Saída: out/risk-occlusion/ (multi.log, summary.json, PNGs, target.log).
set -u

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
BIN="$ROOT/.build/release/hermes-spike0"
TARGET="$ROOT/.build/release/hermes-spike-target"
OUT="$ROOT/out/risk-occlusion"
rm -rf "$OUT"
mkdir -p "$OUT"

caffeinate -d -i -t 30 &
CAFFEINATE_PID=$!

"$TARGET" --windows 2 --layout overlap --trigger "$OUT/never" --status "$OUT/target-status.json" \
  --log "$OUT/target.log" > "$OUT/target.stdout" 2>&1 &
TARGET_PID=$!

for _ in $(seq 1 100); do
  [ -s "$OUT/target-status.json" ] && break
  sleep 0.1
done
if [ ! -s "$OUT/target-status.json" ]; then
  echo "alvo nao abriu janelas" > "$OUT/run.log"
  kill "$TARGET_PID" "$CAFFEINATE_PID" 2>/dev/null
  exit 1
fi
sleep 1

read -r WINDOW_1 WINDOW_2 <<EOF
$(python3 - "$OUT/target-status.json" <<'PY'
import json, sys
windows = json.load(open(sys.argv[1]))["windows"]
print(windows[0]["number"], windows[1]["number"])
PY
)
EOF
echo "alvo: pid=$TARGET_PID janelas=$WINDOW_1,$WINDOW_2 (sobrepostas)" > "$OUT/run.log"

"$BIN" multi --windows "$WINDOW_1,$WINDOW_2" --seconds 10 --fps 30 --out-dir "$OUT" > "$OUT/multi.log" 2>&1
echo "multi rc=$?" >> "$OUT/run.log"
sleep 0.5

kill "$TARGET_PID" 2>/dev/null
wait "$TARGET_PID" 2>/dev/null
kill "$CAFFEINATE_PID" 2>/dev/null
echo "done" >> "$OUT/run.log"
