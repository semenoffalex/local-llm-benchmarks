#!/bin/bash
# Контроль: та же модель на СТАРОМ brew-билде 9690 — изолируем разницу сборок
set -u
G=/Users/semenoffalex/.cache/huggingface/hub/models--openbmb--MiniCPM5-2B-GGUF/snapshots/8ad02b786ab81e33d465e1c80562640c55ab2877/MiniCPM5-2B-Q8_0.gguf
LS=/opt/homebrew/bin/llama-server

pkill -f "[l]lama-server" 2>/dev/null
for i in $(seq 1 30); do
  [ "$(lsof -ti :8080 | wc -l | tr -d ' ')" = "0" ] && break
  sleep 2
done
[ "$(lsof -ti :8080 | wc -l | tr -d ' ')" != "0" ] && { lsof -ti :8080 | xargs -r kill -9; sleep 5; }

echo "=== состояние машины перед контролем ==="
vm_stat | awk '/Pages free/{printf "  свободно %.2f ГБ\n", $3*16384/1073741824}'
sysctl -n vm.swapusage | sed 's/^/  своп:/'
echo "  версия: $($LS --version 2>&1 | head -1)"

"$LS" -m "$G" -c 8192 -ngl 99 -fa on --jinja -np 1 --cache-ram 0 \
      --host 127.0.0.1 --port 8080 > /tmp/llama-minicpm-ctrl.log 2>&1 &
for i in $(seq 1 90); do
  c=$(curl -s -o /dev/null -w '%{http_code}' -m 3 http://127.0.0.1:8080/health)
  [ "$c" = "200" ] && break; sleep 2
done
GOT=$(curl -s http://127.0.0.1:8080/v1/models | python3 -c "import json,sys; print(json.load(sys.stdin)['data'][0]['id'])" 2>/dev/null)
echo "  id: $GOT"
cd ~/Projects/SMAB
echo "=== контрольный замер на 9690 ==="
python3 measure_decode_long.py http://127.0.0.1:8080/v1 "$GOT"
echo "=== ГОТОВО ==="
