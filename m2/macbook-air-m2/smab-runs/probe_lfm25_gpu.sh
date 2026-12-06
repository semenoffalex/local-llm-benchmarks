#!/bin/bash
# LFM2.5: подробный лог загрузки — сколько слоёв и тензоров реально на GPU
set -u
M=/Users/semenoffalex/.cache/huggingface/hub/models--unsloth--LFM2.5-24B-A2B-GGUF/snapshots/aacc77834f6aa568c93b4dbd6d295059736be98c/LFM2.5-24B-A2B-UD-Q4_K_XL.gguf
pkill -f "[l]lama-server" 2>/dev/null; sleep 12
llama-server -v -m "$M" --alias lfm25 -c 2048 -ngl 99 -fa on --jinja -np 1 --cache-ram 0 \
  --host 127.0.0.1 --port 8080 > /tmp/lfm25-verbose.log 2>&1 &
for i in $(seq 1 100); do
  c=$(curl -s -o /dev/null -w '%{http_code}' -m 3 http://127.0.0.1:8080/v1/models)
  [ "$c" = "200" ] && break; sleep 3
done
echo "=== offload ==="
grep -iE "offload|offloaded" /tmp/lfm25-verbose.log | head -8
echo "=== размеры буферов ==="
grep -iE "buffer size|CPU model|MTL|Metal" /tmp/lfm25-verbose.log | head -10
echo "=== тензоры на CPU ==="
echo "  CPU_Mapped: $(grep -c 'CPU_Mapped' /tmp/lfm25-verbose.log)  |  type=CPU: $(grep -c 'type  = CPU' /tmp/lfm25-verbose.log)  |  MTL: $(grep -c 'MTL' /tmp/lfm25-verbose.log)"
grep -iE "type  = CPU" /tmp/lfm25-verbose.log | head -6
