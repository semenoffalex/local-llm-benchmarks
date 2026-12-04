#!/bin/bash
# 26B: KV f16 против q8_0 при разном размере контекста — где предел памяти
set -u
B26=/Users/semenoffalex/.cache/huggingface/hub/models--unsloth--gemma-4-26B-A4B-it-qat-GGUF/snapshots/02749a7b272109255a4c559a80894d3d9777574c
MAIN="$B26/gemma-4-26B-A4B-it-qat-UD-Q4_K_XL.gguf"
MTP="$B26/mtp-gemma-4-26B-A4B-it.gguf"

t() {  # $1=label $2=ctx  остальное — флаги KV
  label="$1"; ctx="$2"; shift 2
  pkill -f "[l]lama-server" 2>/dev/null; sleep 5
  llama-server -m "$MAIN" --alias g26 -c "$ctx" -ngl 99 -fa on --jinja -np 1 \
    --no-mmap --cache-ram 0 --spec-type draft-mtp -md "$MTP" \
    --host 127.0.0.1 --port 8080 "$@" > /tmp/srv26.log 2>&1 &
  for i in $(seq 1 60); do
    c=$(curl -s -o /dev/null -w '%{http_code}' -m 3 http://127.0.0.1:8080/v1/models)
    [ "$c" = "200" ] && break; sleep 3
  done
  echo "########## $label (ctx $ctx) ##########"
  cd ~/Projects/SMAB && python3 measure_gen.py http://127.0.0.1:8080/v1 g26 256 2>&1 | grep -E "декод|TTFT"
  echo "  своп: $(sysctl -n vm.swapusage 2>/dev/null | tr -s ' ')"
  echo
}

t "26B KV q8_0 (как раньше)"       8192 -ctk q8_0
t "26B KV f16, ctx 8192"           8192
t "26B KV f16, ctx 4096"           4096
t "26B KV q8_0/f16, ctx 4096"      4096 -ctk q8_0
echo "=== ГОТОВО ==="
