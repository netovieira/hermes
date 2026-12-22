#!/bin/bash
# Diálogo do sistema (SecurityAgent / senha de administrador): dispara um
# pedido real de autorização via osascript, o watcher detecta e grava o
# recorte. Ao final o osascript é encerrado para fechar o diálogo sem senha.
# Saída: out/risk-dialog-system/.
set -u

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
BIN="$ROOT/.build/release/hermes-spike0"
OUT="$ROOT/out/risk-dialog-system"
rm -rf "$OUT"
mkdir -p "$OUT"

caffeinate -d -i -t 30 &
CAFFEINATE_PID=$!

"$BIN" dialogs --seconds 14 --debug --out-dir "$OUT" > "$OUT/watch.log" 2>&1 &
WATCH_PID=$!

sleep 2
/usr/bin/osascript -e 'do shell script "true" with administrator privileges' > "$OUT/osascript.log" 2>&1 &
OSA_PID=$!

# Dá tempo suficiente para o watcher detectar, iniciar a captura e gravar.
sleep 9
kill "$OSA_PID" 2>/dev/null
wait "$OSA_PID" 2>/dev/null
sleep 1
# Segurança: se o agente de autenticação ficar preso na tela, encerra o pedido.
if pgrep -x SecurityAgent >/dev/null 2>&1; then
  pkill -x SecurityAgent 2>/dev/null
fi

wait "$WATCH_PID"
echo "watch rc=$?" > "$OUT/run.log"

kill "$CAFFEINATE_PID" 2>/dev/null
echo "done" >> "$OUT/run.log"
