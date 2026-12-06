#!/bin/bash
# Подбор глубины драфта DSpark: n_max = 4 / 7 / 12
set -u
G=/Users/semenoffalex/.cache/huggingface/hub/models--openbmb--MiniCPM5-2B-GGUF/snapshots/8ad02b786ab81e33d465e1c80562640c55ab2877/MiniCPM5-2B-Q8_0.gguf
D=/Users/semenoffalex/Projects/SMAB/models/MiniCPM5-2B-DSpark-GGUF/MiniCPM5-2.6B-DSpark.gguf
LS=/Users/semenoffalex/Projects/SMAB/bin/llama-b13004/llama-server
cd ~/Projects/SMAB

for N in 4 7 12; do
  pkill -f "[l]lama-server" 2>/dev/null
  for i in $(seq 1 30); do
    [ "$(lsof -ti :8080 | wc -l | tr -d ' ')" = "0" ] && break; sleep 2
  done
  [ "$(lsof -ti :8080 | wc -l | tr -d ' ')" != "0" ] && { lsof -ti :8080 | xargs -r kill -9; sleep 4; }
  echo
  echo "########## n_max = $N ##########"
  "$LS" -m "$G" -md "$D" --spec-type draft-dspark --spec-draft-n-max "$N" \
        -c 8192 -ngl 99 -fa on --jinja -np 1 --cache-ram 0 \
        --host 127.0.0.1 --port 8080 > "/tmp/llama-dspark-n$N.log" 2>&1 &
  for i in $(seq 1 120); do
    c=$(curl -s -o /dev/null -w '%{http_code}' -m 3 http://127.0.0.1:8080/health)
    [ "$c" = "200" ] && break; sleep 2
  done
  GOT=$(curl -s -m 5 http://127.0.0.1:8080/v1/models | python3 -c "import json,sys; print(json.load(sys.stdin)['data'][0]['id'])" 2>/dev/null)
  python3 measure_decode_long.py http://127.0.0.1:8080/v1 "$GOT" 2>&1 | grep -E "декод"
done

echo
echo "=== статистика принятия драфта (из логов) ==="
grep -ihE "accept|n_drafted|draft.*rate" /tmp/llama-dspark-n*.log 2>/dev/null | tail -8
echo "=== ГОТОВО ==="
