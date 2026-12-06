#!/bin/bash
# AX Engine → SMAB: старт сервера, probe, run, стоп
set -u
cd ~/Projects/SMAB || exit 1
SNAP=$(ls -d ~/.cache/huggingface/hub/models--AutomatosX--AX-Gemma-4-12B-IT-MLX-QAT-OptiQ-4bit-Assistant-MTP/snapshots/*/ | head -1)
MODEL=gemma-4-12b-it-assistant-mtp
BASE=http://127.0.0.1:31418/v1

pkill -f "ax-engine-server" 2>/dev/null
sleep 1
nohup ax-engine serve "$SNAP" > runs/ax-server.log 2>&1 &
echo "ждём AX..."
for i in $(seq 1 40); do
  code=$(curl -s -o /dev/null -w '%{http_code}' -m 3 "$BASE/models")
  [ "$code" = "200" ] && { echo "AX поднялся (HTTP 200)"; break; }
  sleep 5
done
curl -s -m 3 "$BASE/models" | head -c 300; echo

PYTHONPATH=src python3 -m smab probe --model "$MODEL" --base-url "$BASE" \
  --output runs/probe-axengine.json --report runs/probe-axengine.md 2>&1 | tail -4

PYTHONPATH=src python3 -m smab run --model "$MODEL" --base-url "$BASE" \
  --tool-format native --schema-variant original \
  --temperature 0 --max-tokens 512 --seed 0 --timeout 300 \
  --output runs/axengine-native.json --report runs/axengine-native.md 2>&1 | tail -8

echo "=== AX готово ==="
