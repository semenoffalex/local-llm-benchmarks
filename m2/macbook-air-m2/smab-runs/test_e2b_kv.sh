#!/bin/bash
# E2B: KV f16 вместо q8_0 (проверка, не портит ли квантованный KV декод маленькой модели)
set -u
P=/Users/semenoffalex/.cache/huggingface/hub/models--unsloth--gemma-4-E2B-it-qat-GGUF/snapshots/66a399f68ddd113b06dff02fca9523e55465d11d
pkill -f "[l]lama-server" 2>/dev/null; sleep 4
llama-server -m "$P/gemma-4-E2B-it-qat-UD-Q4_K_XL.gguf" --alias gemma-4-e2b \
  -c 8192 -ngl 99 -fa on --jinja -np 1 --no-mmap --cache-ram 0 \
  --host 127.0.0.1 --port 8080 > /tmp/e2b-f16kv.log 2>&1 &
for i in $(seq 1 40); do
  c=$(curl -s -o /dev/null -w '%{http_code}' -m 3 http://127.0.0.1:8080/v1/models)
  [ "$c" = "200" ] && break; sleep 3
done
echo "=== E2B, KV f16 (без -ctk q8_0), без MTP ==="
cd ~/Projects/SMAB && python3 measure_gen.py http://127.0.0.1:8080/v1 gemma-4-e2b 256 2>&1 | tail -5
