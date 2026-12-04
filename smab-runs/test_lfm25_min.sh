#!/bin/bash
# LFM2.5: минимальный след (ctx 2048, q8_0 KV с обеих сторон) — проверка, память ли душит декод
set -u
M=/Users/semenoffalex/.cache/huggingface/hub/models--unsloth--LFM2.5-24B-A2B-GGUF/snapshots/aacc77834f6aa568c93b4dbd6d295059736be98c/LFM2.5-24B-A2B-UD-Q4_K_XL.gguf
pkill -f "[l]lama-server" 2>/dev/null; sleep 20

llama-server -m "$M" --alias lfm25 -c 2048 -ngl 99 -fa on -ctk q8_0 -ctv q8_0 --jinja -np 1 \
  --cache-ram 0 --host 127.0.0.1 --port 8080 > /tmp/lfm25-min.log 2>&1 &
for i in $(seq 1 100); do
  c=$(curl -s -o /dev/null -w '%{http_code}' -m 3 http://127.0.0.1:8080/v1/models)
  [ "$c" = "200" ] && break; sleep 3
done
echo "свободно: $(vm_stat | awk '/Pages free/{printf "%.1f ГБ", $3*16384/1073741824}') | сжато: $(vm_stat | awk '/stored in compressor/{printf "%.1f ГБ", $4*16384/1073741824}') | pageouts: $(vm_stat | awk '/Pageouts/{print $2}')"
cd ~/Projects/SMAB && python3 measure_gen.py http://127.0.0.1:8080/v1 lfm25 256 2>&1 | grep -E "TTFT|декод"
echo "после:   свободно: $(vm_stat | awk '/Pages free/{printf "%.1f ГБ", $3*16384/1073741824}') | сжато: $(vm_stat | awk '/stored in compressor/{printf "%.1f ГБ", $4*16384/1073741824}') | pageouts: $(vm_stat | awk '/Pageouts/{print $2}')"
