#!/bin/bash
# КОНТРОЛЬНЫЙ замер: E2B (эталон 24.8 t/s) в текущем состоянии машины.
# Нужен, чтобы отличить «Granite 8B медленный» от «машина сейчас медленная».
set -u
G=/Users/semenoffalex/.cache/huggingface/hub/models--unsloth--gemma-4-E2B-it-qat-GGUF/snapshots/66a399f68ddd113b06dff02fca9523e55465d11d/gemma-4-E2B-it-qat-UD-Q4_K_XL.gguf
LS=/opt/homebrew/bin/llama-server

pkill -f "[l]lama-server" 2>/dev/null
for i in $(seq 1 30); do
  [ "$(lsof -ti :8080 | wc -l | tr -d ' ')" = "0" ] && break
  sleep 2
done
[ "$(lsof -ti :8080 | wc -l | tr -d ' ')" != "0" ] && { lsof -ti :8080 | xargs -r kill -9; sleep 5; }

"$LS" -m "$G" -c 8192 -ngl 99 -fa on --jinja -np 1 --cache-ram 0 \
      --host 127.0.0.1 --port 8080 > /tmp/llama-e2b-control.log 2>&1 &
for i in $(seq 1 90); do
  c=$(curl -s -o /dev/null -w '%{http_code}' -m 3 http://127.0.0.1:8080/health)
  [ "$c" = "200" ] && break; sleep 2
done
GOT=$(curl -s -m 5 http://127.0.0.1:8080/v1/models | python3 -c "import json,sys; print(json.load(sys.stdin)['data'][0]['id'])" 2>/dev/null)
case "$GOT" in
  *E2B*|*e2b*) echo "id модели: $GOT ✓ (контроль)" ;;
  *) echo "!! ОТВЕЧАЕТ ЧУЖАЯ МОДЕЛЬ: '$GOT'"; exit 1 ;;
esac
echo "память: свободно $(vm_stat | awk '/Pages free/{printf "%.1f ГБ", $3*16384/1073741824}'), $(sysctl -n vm.swapusage)"

cd ~/Projects/SMAB
echo "########## E2B контроль: декод ##########"
python3 measure_gen.py http://127.0.0.1:8080/v1 gemma-4-E2B-it-qat-UD-Q4_K_XL.gguf 192 2>&1 | grep -E "TTFT|декод|prompt_tokens" | head -4
echo
echo "=== ГОТОВО: на :8080 стоит E2B ==="
