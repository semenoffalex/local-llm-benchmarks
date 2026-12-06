#!/bin/bash
# Gemma 4 E2B: замер декода без MTP и с MTP (llama.cpp, M2 Air 24GB)
set -u
P=/Users/semenoffalex/.cache/huggingface/hub/models--unsloth--gemma-4-E2B-it-qat-GGUF/snapshots/66a399f68ddd113b06dff02fca9523e55465d11d
MAIN=$P/gemma-4-E2B-it-qat-UD-Q4_K_XL.gguf
MTP=$P/mtp-gemma-4-E2B-it.gguf
LOG=/tmp/e2b-server.log

start_and_wait() {
  pkill -f "[l]lama-server" 2>/dev/null; sleep 4
  nohup llama-server -m "$MAIN" --alias gemma-4-e2b -c 8192 -ngl 99 -fa on -ctk q8_0 \
    --jinja -np 1 --no-mmap --cache-ram 0 --host 127.0.0.1 --port 8080 "$@" > "$LOG" 2>&1 &
  for i in $(seq 1 60); do
    code=$(curl -s -o /dev/null -w '%{http_code}' -m 3 http://127.0.0.1:8080/v1/models)
    [ "$code" = "200" ] && return 0
    sleep 3
  done
  echo "!! сервер не поднялся"; tail -5 "$LOG"; return 1
}

echo "########## 1. E2B БЕЗ MTP ##########"
start_and_wait && cd ~/Projects/SMAB && python3 measure_gen.py http://127.0.0.1:8080/v1 gemma-4-e2b 256

echo
echo "########## 2. E2B С MTP (draft-mtp) ##########"
start_and_wait --spec-type draft-mtp -md "$MTP" && cd ~/Projects/SMAB && python3 measure_gen.py http://127.0.0.1:8080/v1 gemma-4-e2b 256

echo
echo "=== ГОТОВО: сервер с MTP остаётся поднятым ==="
curl -s -m 5 http://127.0.0.1:8080/v1/models | head -c 200
