#!/bin/bash
# Risco A (complemento) — popover e tooltip isolados, cada um em um processo
# novo do alvo. Sem o diálogo modal antes (que pausa o redraw da janela e abre
# um buraco no vídeo). Roda no Terminal do Mac. Saída: out/risk-a-popover/.
set -u

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
BIN="$ROOT/.build/release/hermes-spike0"
TARGET="$ROOT/.build/release/hermes-spike-target"
OUT="$ROOT/out/risk-a-popover"
rm -rf "$OUT"
mkdir -p "$OUT/popover/frames" "$OUT/tooltip/frames"

caffeinate -d -i -t 45 &
CAFFEINATE_PID=$!

extract_frames() {
  local dir="$1" movie="$2"
  shift 2
  local names="$*"
  local times
  times=$(python3 - "$dir" "$names" <<'PY'
import json, os, re, sys
out, names = sys.argv[1], sys.argv[2].split()
status = json.load(open(os.path.join(out, "target-status.json")))
log = open(os.path.join(out, "record.log")).read()
match = re.search(r"capture started at epoch ([0-9.]+)", log)
start = float(match.group(1)) if match else None
events = {e["name"]: e["epoch"] for e in status.get("events", [])}
mapping, times = [], []
if start is not None:
    for name in names:
        epoch = events.get(name)
        if epoch is None:
            continue
        relative = epoch - start
        if relative < 0:
            continue
        mapping.append("%s=%.2fs" % (name, relative))
        times.append("%.2f" % relative)
open(os.path.join(out, "frame-map.txt"), "w").write(" ".join(mapping) + "\n")
print(",".join(times))
PY
)
  if [ -n "$times" ]; then
    "$BIN" frames --input "$movie" --times "$times" --out-dir "$dir/frames" > "$dir/frames.log" 2>&1
    echo "frames rc=$?" >> "$dir/run.log"
  else
    echo "sem tempos para extrair quadros" >> "$dir/run.log"
  fi
}

run_case() {
  local phase="$1" seconds="$2"
  shift 2
  local event_names="$*"
  local dir="$OUT/$phase"
  "$TARGET" --windows 1 --only "$phase" --trigger "$dir/go" --status "$dir/target-status.json" \
    --log "$dir/target.log" > "$dir/target.stdout" 2>&1 &
  local target_pid=$!
  for _ in $(seq 1 100); do
    [ -s "$dir/target-status.json" ] && break
    sleep 0.1
  done
  if [ ! -s "$dir/target-status.json" ]; then
    echo "alvo nao abriu ($phase)" > "$dir/run.log"
    kill "$target_pid" 2>/dev/null
    return 1
  fi
  local window_id
  window_id=$(python3 - "$dir/target-status.json" <<'PY'
import json, sys
print(json.load(open(sys.argv[1]))["windows"][0]["number"])
PY
)
  echo "alvo: pid=$target_pid janela=$window_id fase=$phase" > "$dir/run.log"
  "$BIN" record --window "$window_id" --seconds "$seconds" --fps 30 --out "$dir/risk-a-$phase.mov" > "$dir/record.log" 2>&1 &
  local record_pid=$!
  sleep 2
  touch "$dir/go"
  wait "$record_pid"
  echo "record rc=$?" >> "$dir/run.log"
  sleep 0.8
  extract_frames "$dir" "$dir/risk-a-$phase.mov" "$event_names"
  kill "$target_pid" 2>/dev/null
  wait "$target_pid" 2>/dev/null
}

run_case popover 9 "popover-open-snapshot"
run_case tooltip 9 "tooltip-1.2s tooltip-2.2s tooltip-3.5s"

kill "$CAFFEINATE_PID" 2>/dev/null
echo "done" > "$OUT/run.log"
