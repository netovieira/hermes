#!/bin/bash
# Risco B do Spike 0 — duas SCStreams simultâneas, uma por janela, cada uma
# com resolução/taxa próprias? Roda no Terminal do Mac (herda a permissão de
# Gravação de Tela). Saída: out/risk-b/ (multi.log, summary.json, PNGs).
set -u

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
BIN="$ROOT/.build/release/hermes-spike0"
TARGET="$ROOT/.build/release/hermes-spike-target"
OUT="$ROOT/out/risk-b"
mkdir -p "$OUT"
rm -f "$OUT"/*.png "$OUT"/*.json "$OUT"/*.log "$OUT"/*.stdout "$OUT/never"

caffeinate -d -i -t 40 &
CAFFEINATE_PID=$!

# Alvo com 2 janelas animadas; o gatilho nunca é criado, então não há popups.
"$TARGET" --windows 2 --trigger "$OUT/never" --status "$OUT/target-status.json" --log "$OUT/target.log" \
  > "$OUT/target.stdout" 2>&1 &
TARGET_PID=$!

for _ in $(seq 1 100); do
  [ -s "$OUT/target-status.json" ] && break
  sleep 0.1
done
if [ ! -s "$OUT/target-status.json" ]; then
  echo "alvo nao abriu janelas (veja $OUT/target.stdout)" > "$OUT/run.log"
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
echo "alvo: pid=$TARGET_PID janelas=$WINDOW_1,$WINDOW_2" > "$OUT/run.log"

# Linha de base: uma janela sozinha, mesma taxa pedida (8s).
"$BIN" record --window "$WINDOW_1" --seconds 8 --fps 30 --out "$OUT/baseline.mov" > "$OUT/baseline.log" 2>&1
echo "baseline rc=$?" >> "$OUT/run.log"

"$BIN" multi --windows "$WINDOW_1,$WINDOW_2" --seconds 10 --fps 30 --out-dir "$OUT" > "$OUT/multi.log" 2>&1
echo "multi rc=$?" >> "$OUT/run.log"
sleep 0.5

kill "$TARGET_PID" 2>/dev/null
wait "$TARGET_PID" 2>/dev/null
kill "$CAFFEINATE_PID" 2>/dev/null
echo "done" >> "$OUT/run.log"
