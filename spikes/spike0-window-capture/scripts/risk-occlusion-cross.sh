#!/bin/bash
# Oclusão entre processos diferentes: dois apps alvo na mesma posição; o
# segundo cobre totalmente o primeiro. Mede se as duas janelas continuam
# recebendo ~30 fps e se a de baixo continua animando (captura por janela).
# Saída: out/risk-occlusion-cross/.
set -u

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
BIN="$ROOT/.build/release/hermes-spike0"
TARGET="$ROOT/.build/release/hermes-spike-target"
OUT="$ROOT/out/risk-occlusion-cross"
rm -rf "$OUT"
mkdir -p "$OUT"

caffeinate -d -i -t 30 &
CAFFEINATE_PID=$!

start_target() {
  local name="$1"
  "$TARGET" --windows 1 --trigger "$OUT/never" --status "$OUT/$name-status.json" \
    --log "$OUT/$name.log" > "$OUT/$name.stdout" 2>&1 &
  local pid=$!
  for _ in $(seq 1 100); do
    [ -s "$OUT/$name-status.json" ] && break
    sleep 0.1
  done
  echo "$pid"
}

PID_A=$(start_target a)
sleep 0.5
PID_B=$(start_target b)
sleep 1.5

read -r WINDOW_A WINDOW_B <<EOF
$(python3 - "$OUT/a-status.json" "$OUT/b-status.json" <<'PY'
import json, sys
a = json.load(open(sys.argv[1]))["windows"][0]["number"]
b = json.load(open(sys.argv[2]))["windows"][0]["number"]
print(a, b)
PY
)
EOF
echo "A: pid=$PID_A janela=$WINDOW_A | B (por cima): pid=$PID_B janela=$WINDOW_B" > "$OUT/run.log"

# Evidência visual: a tela do Mac deve mostrar apenas a janela B.
screencapture -x "$OUT/screen.png" 2>> "$OUT/run.log"

"$BIN" multi --windows "$WINDOW_A,$WINDOW_B" --seconds 10 --fps 30 --out-dir "$OUT" > "$OUT/multi.log" 2>&1
echo "multi rc=$?" >> "$OUT/run.log"
sleep 0.5

kill "$PID_A" "$PID_B" 2>/dev/null
wait "$PID_A" "$PID_B" 2>/dev/null
kill "$CAFFEINATE_PID" 2>/dev/null
echo "done" >> "$OUT/run.log"
