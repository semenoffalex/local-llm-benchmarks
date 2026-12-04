#!/bin/bash
# Gemma 4 E4B: замер декода/префилла без MTP и с MTP-драфтером
set -u
D=/Users/semenoffalex/.cache/huggingface/hub/models--unsloth--gemma-4-E4B-it-qat-GGUF/snapshots/8c5a9e4fd5482e2be20fe0bf013b4c262a8f4265
MAIN="$D/gemma-4-E4B-it-qat-UD-Q4_K_XL.gguf"
MTP="$D/mtp-gemma-4-E4B-it.gguf"

run() {  # $1=label   дальше флаги
  label="$1"; shift
  pkill -f "[l]lama-server" 2>/dev/null; sleep 8
  llama-server -m "$MAIN" --alias e4b -c 8192 -ngl 99 -fa on --jinja -np 1 --cache-ram 0 \
    --host 127.0.0.1 --port 8080 "$@" > /tmp/e4b-$$.log 2>&1 &
  for i in $(seq 1 60); do
    c=$(curl -s -o /dev/null -w '%{http_code}' -m 3 http://127.0.0.1:8080/v1/models)
    [ "$c" = "200" ] && break; sleep 3
  done
  echo "########## $label ##########"
  cd ~/Projects/SMAB && python3 measure_gen.py http://127.0.0.1:8080/v1 e4b 256 2>&1 | grep -E "TTFT|декод"
  grep -h "draft acceptance" /tmp/e4b-$$.log | tail -1 | sed 's/.*draft acceptance/  приём драфта/'
  echo
}

run "E4B без MTP (KV f16)"
run "E4B + MTP (KV f16)"  --spec-type draft-mtp -md "$MTP"
echo "=== ГОТОВО: на :8080 остался вариант с MTP ==="
