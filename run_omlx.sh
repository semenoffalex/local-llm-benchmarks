#!/bin/bash
# oMLX → SMAB: старт сервера с явным ключом, probe, run
set -u
cd ~/Projects/SMAB || exit 1
MODEL=gemma-4-12b-it-4bit
BASE=http://127.0.0.1:8008/v1
export SMAB_API_KEY=smab1234

pkill -f "[o]mlx" 2>/dev/null
sleep 3
nohup omlx serve --model-dir ~/omlx-models --host 127.0.0.1 --port 8008 \
  --api-key "$SMAB_API_KEY" > runs/omlx-server.log 2>&1 &
echo "ждём oMLX..."
for i in $(seq 1 60); do
  code=$(curl -s -o /dev/null -w '%{http_code}' -m 3 -H "Authorization: Bearer $SMAB_API_KEY" "$BASE/models")
  [ "$code" = "200" ] && { echo "oMLX поднялся (HTTP 200)"; break; }
  sleep 5
done
curl -s -m 5 -H "Authorization: Bearer $SMAB_API_KEY" "$BASE/models" | head -c 400; echo

PYTHONPATH=src python3 -m smab probe --model "$MODEL" --base-url "$BASE" \
  --output runs/probe-omlx.json --report runs/probe-omlx.md 2>&1 | tail -4

PYTHONPATH=src python3 -m smab run --model "$MODEL" --base-url "$BASE" \
  --tool-format native --schema-variant original \
  --temperature 0 --max-tokens 512 --seed 0 --timeout 300 \
  --extra-body '{"enable_thinking": false}' \
  --output runs/omlx-native.json --report runs/omlx-native.md 2>&1 | tail -8

echo "=== oMLX готово ==="
