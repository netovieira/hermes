#!/bin/bash
# Pergunta de arquitetura: dá para capturar uma janela que some da tela do Mac
# (fora da tela, orderOut, minimizada, alpha 0) e continuar transmitindo?
# Cada modo roda em processo novo do alvo, com record de 9s; a janela some 2s
# depois do gatilho. Saída: out/risk-hidden/<modo>/.
set -u

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
BIN="$ROOT/.build/release/hermes-spike0"
TARGET="$ROOT/.build/release/hermes-spike-target"
OUT="$ROOT/out/risk-hidden"
mkdir -p "$OUT"

MODES=("$@")
if [ "${#MODES[@]}" -eq 0 ]; then
  MODES=(offscreen orderout miniaturize alpha0)
fi

caffeinate -d -i -t 70 &
CAFFEINATE_PID=$!

for MODE in "${MODES[@]}"; do
  DIR="$OUT/$MODE"
  rm -rf "$DIR"
  mkdir -p "$DIR/frames"
  "$TARGET" --windows 1 --hide-mode "$MODE" --trigger "$DIR/go" --status "$DIR/target-status.json" \
    --log "$DIR/target.log" > "$DIR/target.stdout" 2>&1 &
  TARGET_PID=$!
  for _ in $(seq 1 100); do
    [ -s "$DIR/target-status.json" ] && break
    sleep 0.1
  done
  if [ ! -s "$DIR/target-status.json" ]; then
    echo "alvo nao abriu ($MODE)" > "$DIR/run.log"
    kill "$TARGET_PID" 2>/dev/null
    continue
  fi
  WINDOW_ID=$(python3 - "$DIR/target-status.json" <<'PY'
import json, sys
print(json.load(open(sys.argv[1]))["windows"][0]["number"])
PY
)
  echo "alvo: pid=$TARGET_PID janela=$WINDOW_ID modo=$MODE" > "$DIR/run.log"
  "$BIN" record --window "$WINDOW_ID" --seconds 9 --fps 30 --out "$DIR/risk-hidden-$MODE.mov" > "$DIR/record.log" 2>&1 &
  RECORD_PID=$!
  sleep 2
  touch "$DIR/go"
  wait "$RECORD_PID"
  echo "record rc=$?" >> "$DIR/run.log"
  sleep 0.8
  TIMES=$(python3 - "$DIR" <<'PY'
import json, os, re, sys
out = sys.argv[1]
status = json.load(open(os.path.join(out, "target-status.json")))
log = open(os.path.join(out, "record.log")).read()
match = re.search(r"capture started at epoch ([0-9.]+)", log)
start = float(match.group(1)) if match else None
events = {e["name"]: e["epoch"] for e in status.get("events", [])}
wanted = ["trigger", "hidden-0.6s", "hidden-1.6s", "hidden-2.6s"]
mapping, times = [], []
if start is not None:
    for label in wanted:
        if label == "trigger":
            epoch = next((e["epoch"] for e in status.get("events", []) if e["name"].startswith("trigger:")), None)
        else:
            epoch = next((e["epoch"] for e in status.get("events", []) if e["name"].endswith(label)), None)
        if epoch is None:
            continue
        relative = epoch - start
        if relative < 0:
            continue
        mapping.append("%s=%.2fs" % (label, relative))
        times.append("%.2f" % relative)
open(os.path.join(out, "frame-map.txt"), "w").write(" ".join(mapping) + "\n")
print(",".join(times))
PY
)
  if [ -n "$TIMES" ]; then
    "$BIN" frames --input "$DIR/risk-hidden-$MODE.mov" --times "$TIMES" --out-dir "$DIR/frames" > "$DIR/frames.log" 2>&1
    echo "frames rc=$?" >> "$DIR/run.log"
  fi
  kill "$TARGET_PID" 2>/dev/null
  wait "$TARGET_PID" 2>/dev/null
done

kill "$CAFFEINATE_PID" 2>/dev/null
echo "done" > "$OUT/run.log"
