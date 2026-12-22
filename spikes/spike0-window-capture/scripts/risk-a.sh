#!/bin/bash
# Risco A do Spike 0 — menus/popups/diálogos aparecem na captura isolada de
# UMA janela? Roda no Terminal do Mac (herda a permissão de Gravação de Tela).
# Saída: out/risk-a/ (record.log, target.log, risk-a.mov, frames/*.png).
set -u

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
BIN="$ROOT/.build/release/hermes-spike0"
TARGET="$ROOT/.build/release/hermes-spike-target"
OUT="$ROOT/out/risk-a"
mkdir -p "$OUT/frames"
rm -f "$OUT"/*.log "$OUT"/*.json "$OUT"/*.mov "$OUT"/*.txt "$OUT"/*.stdout "$OUT/go" "$OUT/frames"/*.png

# Mantém a tela acesa durante a gravação (o display dorme em 10s por padrão).
caffeinate -d -i -t 45 &
CAFFEINATE_PID=$!

# Alvo controlado: abre 1 janela e só dispara a sequência quando out/go existir.
"$TARGET" --windows 1 --trigger "$OUT/go" --status "$OUT/target-status.json" --log "$OUT/target.log" \
  > "$OUT/target.stdout" 2>&1 &
TARGET_PID=$!

for _ in $(seq 1 100); do
  [ -s "$OUT/target-status.json" ] && break
  sleep 0.1
done
if [ ! -s "$OUT/target-status.json" ]; then
  echo "alvo nao abriu janela (veja $OUT/target.stdout)" > "$OUT/run.log"
  kill "$TARGET_PID" "$CAFFEINATE_PID" 2>/dev/null
  exit 1
fi

WINDOW_ID=$(python3 - "$OUT/target-status.json" <<'PY'
import json, sys
print(json.load(open(sys.argv[1]))["windows"][0]["number"])
PY
)
echo "alvo: pid=$TARGET_PID janela=$WINDOW_ID" > "$OUT/run.log"

# Grava 18s; o gatilho é acionado 2s depois (pré-roll para o capture estabilizar).
"$BIN" record --window "$WINDOW_ID" --seconds 18 --fps 30 --out "$OUT/risk-a.mov" > "$OUT/record.log" 2>&1 &
RECORD_PID=$!
sleep 2
touch "$OUT/go"
wait "$RECORD_PID"
echo "record rc=$?" >> "$OUT/run.log"
sleep 1

# Mapeia cada momento-chave do alvo para o tempo relativo do .mov e extrai PNGs.
FRAME_TIMES=$(python3 - "$OUT" <<'PY'
import json, os, re, sys

out = sys.argv[1]
status = json.load(open(os.path.join(out, "target-status.json")))
record_log = open(os.path.join(out, "record.log")).read()
match = re.search(r"capture started at epoch ([0-9.]+)", record_log)
start = float(match.group(1)) if match else None
events = status.get("events", [])

# Popover e tooltip são testados isoladamente por scripts/risk-a-popover.sh:
# o diálogo modal pausa o redraw da janela e abre um buraco no vídeo nessa fase.
targets = [
    ("baseline", "trigger:"),             # janela sem popup
    ("menu", "menu-open-snapshot"),
    ("sheet", "sheet-open-snapshot"),
    ("alert", "alert-open-snapshot"),
    ("context-menu", "context-menu-open-snapshot"),
]
mapping = []
times = []
if start is not None:
    for label, prefix in targets:
        if prefix.endswith(":"):
            epoch = next((e["epoch"] for e in events if e["name"].startswith(prefix)), None)
        else:
            epoch = next((e["epoch"] for e in events if e["name"] == prefix), None)
        if epoch is None:
            continue
        relative = epoch - start
        if relative < 0:
            continue
        mapping.append(f"{label}={relative:.2f}s")
        times.append(f"{relative:.2f}")

open(os.path.join(out, "frame-map.txt"), "w").write(" ".join(mapping) + "\n")
print(",".join(times))
PY
)
if [ -n "$FRAME_TIMES" ]; then
  "$BIN" frames --input "$OUT/risk-a.mov" --times "$FRAME_TIMES" --out-dir "$OUT/frames" > "$OUT/frames.log" 2>&1
  echo "frames rc=$?" >> "$OUT/run.log"
else
  echo "sem tempos para extrair quadros" >> "$OUT/run.log"
fi

kill "$TARGET_PID" 2>/dev/null
wait "$TARGET_PID" 2>/dev/null
kill "$CAFFEINATE_PID" 2>/dev/null
echo "done" >> "$OUT/run.log"
