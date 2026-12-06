#!/bin/bash
# KV f16 против q8_0: E2B+MTP и 26B A4B+MTP
set -u
E2B=/Users/semenoffalex/.cache/huggingface/hub/models--unsloth--gemma-4-E2B-it-qat-GGUF/snapshots/66a399f68ddd113b06dff02fca9523e55465d11d
B26=/Users/semenoffalex/.cache/huggingface/hub/models--unsloth--gemma-4-26B-A4B-it-qat-GGUF/snapshots/02749a7b272109255a4c559a80894d3d9777574c

run() {  # $1=label $2=main $3=alias  остальное — флаги
  label="$1"; main="$2"; alias="$3"; shift 3
  pkill -f "[l]lama-server" 2>/dev/null; sleep 5
  llama-server -m "$main" --alias "$alias" -c 8192 -ngl 99 -fa on --jinja -np 1 \
    --no-mmap --cache-ram 0 --host 127.0.0.1 --port 8080 "$@" > /tmp/srv-$$.log 2>&1 &
  for i in $(seq 1 60); do
    c=$(curl -s -o /dev/null -w '%{http_code}' -m 3 http://127.0.0.1:8080/v1/models)
    [ "$c" = "200" ] && break; sleep 3
  done
  echo "########## $label ##########"
  cd ~/Projects/SMAB && python3 measure_gen.py http://127.0.0.1:8080/v1 "$alias" 256 2>&1 | tail -4
  grep -h "draft acceptance" /tmp/srv-$$.log | tail -1
  echo
}

run "E2B + MTP, KV f16"   "$E2B/gemma-4-E2B-it-qat-UD-Q4_K_XL.gguf" gemma-4-e2b --spec-type draft-mtp -md "$E2B/mtp-gemma-4-E2B-it.gguf"
run "26B A4B + MTP, KV f16" "$B26/gemma-4-26B-A4B-it-qat-UD-Q4_K_XL.gguf" gemma-4-26b --spec-type draft-mtp -md "$B26/mtp-gemma-4-26B-A4B-it.gguf"
run "26B A4B БЕЗ MTP, KV f16" "$B26/gemma-4-26B-A4B-it-qat-UD-Q4_K_XL.gguf" gemma-4-26b
echo "=== ГОТОВО ==="
