#!/bin/bash
# MiniCPM5-2B 8-bit MLX (2.67 ГБ, сконвертирован локально): парсинг + скорость + SMAB
set -u
MODEL=/Users/semenoffalex/Projects/SMAB/models/MiniCPM5-2B-8bit
PY=/opt/miniconda3/envs/mlx_inference/bin

pkill -f "[m]lx_lm.server" 2>/dev/null
pkill -f "[l]lama-server" 2>/dev/null
for i in $(seq 1 30); do
  [ "$(lsof -ti :8080 | wc -l | tr -d ' ')" = "0" ] && break
  sleep 2
done
[ "$(lsof -ti :8080 | wc -l | tr -d ' ')" != "0" ] && { lsof -ti :8080 | xargs -r kill -9; sleep 5; }
echo "память до старта: свободно $(vm_stat | awk '/Pages free/{printf "%.1f ГБ", $3*16384/1073741824}'), $(sysctl -n vm.swapusage)"

"$PY/mlx_lm.server" --model "$MODEL" --host 127.0.0.1 --port 8080 --log-level WARNING \
  > /tmp/mlx-minicpm8.log 2>&1 &
for i in $(seq 1 120); do
  c=$(curl -s -o /dev/null -w '%{http_code}' -m 3 http://127.0.0.1:8080/v1/models)
  [ "$c" = "200" ] && break; sleep 2
done
if ! curl -s -m 5 http://127.0.0.1:8080/v1/models >/dev/null 2>&1; then
  echo "!! не поднялся:"; tail -20 /tmp/mlx-minicpm8.log; exit 1
fi
GOT=$(curl -s http://127.0.0.1:8080/v1/models | python3 -c "import json,sys; print(json.load(sys.stdin)['data'][0]['id'])")
echo "id модели: $GOT"
echo "память после старта: свободно $(vm_stat | awk '/Pages free/{printf "%.1f ГБ", $3*16384/1073741824}')"

cd ~/Projects/SMAB
echo
echo "########## скорость 8-bit ##########"
python3 measure_decode_long.py http://127.0.0.1:8080/v1 "$GOT"
echo
echo "########## probe ##########"
PYTHONPATH=src python3 -m smab probe --model "$GOT" --base-url http://127.0.0.1:8080/v1 2>&1 | tail -4
echo
echo "########## SMAB (thinking off) ##########"
PYTHONPATH=src python3 -m smab run --model "$GOT" --base-url http://127.0.0.1:8080/v1 \
  --tool-format native --schema-variant original --temperature 0 --max-tokens 512 --seed 0 --timeout 900 \
  --extra-body '{"chat_template_kwargs":{"enable_thinking":false}}' \
  --output runs/mlx-minicpm5-2b-8bit-native.json --report runs/mlx-minicpm5-2b-8bit-native.md 2>&1 | tail -6
echo
echo "=== ГОТОВО: сервер на :8080 остаётся ==="
