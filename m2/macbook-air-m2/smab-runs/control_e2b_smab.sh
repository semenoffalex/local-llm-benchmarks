#!/bin/bash
# ЛИКВИДНОЕ сравнение: SMAB на E2B в ТЕКУЩЕМ (тёплом) состоянии машины.
# Нужен для честного сопоставления с MiniCPM5+DSpark, а не с утренними цифрами.
set -u
G=/Users/semenoffalex/.cache/huggingface/hub/models--unsloth--gemma-4-E2B-it-qat-GGUF/snapshots/66a399f68ddd113b06dff02fca9523e55465d11d/gemma-4-E2B-it-qat-UD-Q4_K_XL.gguf
LS=/opt/homebrew/bin/llama-server

pkill -f "[l]lama-server" 2>/dev/null
for i in $(seq 1 30); do
  [ "$(lsof -ti :8080 | wc -l | tr -d ' ')" = "0" ] && break; sleep 2
done
[ "$(lsof -ti :8080 | wc -l | tr -d ' ')" != "0" ] && { lsof -ti :8080 | xargs -r kill -9; sleep 5; }

M="gemma-4-E2B-it-qat-UD-Q4_K_XL.gguf"
echo "=== старт E2B (тёплое состояние) ==="
"$LS" -m "$G" -c 8192 -ngl 99 -fa on --jinja -np 1 --cache-ram 0 \
      --host 127.0.0.1 --port 8080 > /tmp/llama-e2b-smab.log 2>&1 &
for i in $(seq 1 90); do
  c=$(curl -s -o /dev/null -w '%{http_code}' -m 3 http://127.0.0.1:8080/health)
  [ "$c" = "200" ] && break; sleep 2
done
GOT=$(curl -s -m 5 http://127.0.0.1:8080/v1/models | python3 -c "import json,sys; print(json.load(sys.stdin)['data'][0]['id'])" 2>/dev/null)
case "$GOT" in
  *E2B*|*e2b*) echo "  id: $GOT ✓" ;;
  *) echo "  !! чужая модель '$GOT' — отмена"; exit 1 ;;
esac
echo "  свободно: $(vm_stat | awk '/Pages free/{printf "%.2f ГБ", $3*16384/1073741824}')"

cd ~/Projects/SMAB
echo "########## декод в текущем состоянии ##########"
python3 measure_gen.py http://127.0.0.1:8080/v1 "$M" 192 2>&1 | grep -E "TTFT|декод" | head -3

echo "########## SMAB (тёплое состояние) ##########"
PYTHONPATH=src python3 -m smab run --model "$M" --base-url http://127.0.0.1:8080/v1 \
  --tool-format native --schema-variant original --temperature 0 --max-tokens 512 --seed 0 --timeout 900 \
  --output runs/llamacpp-e2b-warm-native.json --report runs/llamacpp-e2b-warm-native.md 2>&1 | tail -5
echo "=== ГОТОВО ==="
