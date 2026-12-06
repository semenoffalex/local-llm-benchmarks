#!/bin/bash
# Gemma 4 26B A4B (MoE, GGUF UD-Q4_K_XL) на llama.cpp: базовый декод vs MTP, затем SMAB
set -u
P=/Users/semenoffalex/.cache/huggingface/hub/models--unsloth--gemma-4-26B-A4B-it-qat-GGUF/snapshots/02749a7b272109255a4c559a80894d3d9777574c
MAIN=$P/gemma-4-26B-A4B-it-qat-UD-Q4_K_XL.gguf
MTP=$P/mtp-gemma-4-26B-A4B-it.gguf
SMAB=~/Projects/SMAB
LOG=$SMAB/runs/llamacpp-server.log

start_server() {
  pkill -f "[l]lama-server" 2>/dev/null
  sleep 5
  nohup llama-server -m "$MAIN" --alias gemma-4-26b-a4b \
    -c 8192 -ngl 99 -fa on -ctk q8_0 --jinja -np 1 --no-mmap --cache-ram 0 \
    --host 127.0.0.1 --port 8080 "$@" > "$LOG" 2>&1 &
  for i in $(seq 1 90); do
    code=$(curl -s -o /dev/null -w '%{http_code}' -m 3 http://127.0.0.1:8080/v1/models)
    if [ "$code" = "200" ]; then echo "сервер поднялся"; return 0; fi
    sleep 5
  done
  echo "СЕРВЕР НЕ ПОДНЯЛСЯ"; tail -5 "$LOG"; return 1
}

cd "$SMAB" || exit 1

echo "########## 1. БЕЗ MTP (базовый декод) ##########"
start_server || exit 1
python3 measure_gen.py http://127.0.0.1:8080/v1 gemma-4-26b-a4b 256

echo
echo "########## 2. С MTP (--spec-type draft-mtp) ##########"
start_server --spec-type draft-mtp -md "$MTP" || exit 1
python3 measure_gen.py http://127.0.0.1:8080/v1 gemma-4-26b-a4b 256

echo
echo "########## 3. SMAB probe ##########"
PYTHONPATH=src python3 -m smab probe --model gemma-4-26b-a4b \
  --base-url http://127.0.0.1:8080/v1 \
  --output runs/probe-llamacpp-26b.json --report runs/probe-llamacpp-26b.md 2>&1 | tail -4

echo
echo "########## 4. SMAB run (28 эпизодов) ##########"
PYTHONPATH=src python3 -m smab run --model gemma-4-26b-a4b \
  --base-url http://127.0.0.1:8080/v1 \
  --tool-format native --schema-variant original \
  --temperature 0 --max-tokens 512 --seed 0 --timeout 300 \
  --extra-body '{"enable_thinking": false}' \
  --output runs/llamacpp-26b-native.json --report runs/llamacpp-26b-native.md 2>&1 | tail -8

echo "=== ГОТОВО ==="
