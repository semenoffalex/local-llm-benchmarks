#!/bin/bash
# LFM2.5: где лежат тензоры (CPU vs Metal) и влияние -fa off
set -u
M=/Users/semenoffalex/.cache/huggingface/hub/models--unsloth--LFM2.5-24B-A2B-GGUF/snapshots/aacc77834f6aa568c93b4dbd6d295059736be98c/LFM2.5-24B-A2B-UD-Q4_K_XL.gguf

probe() {  # $1=label  дальше флаги
  label="$1"; shift
  pkill -f "[l]lama-server" 2>/dev/null; sleep 12
  llama-server -m "$M" --alias lfm25 -c 2048 -ngl 99 --jinja -np 1 --cache-ram 0 \
    --host 127.0.0.1 --port 8080 "$@" > /tmp/lfm25-$$.log 2>&1 &
  for i in $(seq 1 100); do
    c=$(curl -s -o /dev/null -w '%{http_code}' -m 3 http://127.0.0.1:8080/v1/models)
    [ "$c" = "200" ] && break; sleep 3
  done
  echo "########## $label ##########"
  echo "  CPU-тензоры: $(grep -ciE "assigned to CPU|CPU_Mapped" /tmp/lfm25-$$.log) строк | Metal: $(grep -ciE "Meta[l|]" /tmp/lfm25-$$.log) строк"
  cd ~/Projects/SMAB && python3 measure_gen.py http://127.0.0.1:8080/v1 lfm25 256 2>&1 | grep -E "TTFT|декод"
  echo
}

probe "LFM2.5 -fa on (как было)"  -fa on
probe "LFM2.5 -fa off"            -fa off
echo "=== ГОТОВО ==="
