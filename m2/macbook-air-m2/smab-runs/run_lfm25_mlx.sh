#!/bin/bash
# LFM2.5-24B-A2B на MLX (mlx-lm 0.32.2): запуск + замер декода и префилла
set -u
M=/Users/semenoffalex/.cache/huggingface/hub/models--LiquidAI--LFM2.5-24B-A2B-MLX-4bit/snapshots/667408d494bde191c2cb9dd4f4549827816b9275
# ВАЖНО: mlx_lm.server требует ТОЧНЫЙ id модели (алиас вида "lfm25" он уводит в HF → 404),
# и эндпоинта /completion (ед.ч.) не существует — только /v1/chat/completions и /v1/completions.
MODEL="LiquidAI/LFM2.5-24B-A2B-MLX-4bit"
PY=/opt/miniconda3/envs/mlx_inference/bin

pkill -f "[l]lama-server" 2>/dev/null; sleep 5
echo "свободно до старта: $(vm_stat | awk '/Pages free/{printf "%.1f ГБ", $3*16384/1073741824}')"

"$PY/mlx_lm.server" --model "$SNAP" --host 127.0.0.1 --port 8080 --log-level INFO \
  > /tmp/mlx-lfm25.log 2>&1 &

for i in $(seq 1 120); do
  c=$(curl -s -o /dev/null -w '%{http_code}' -m 3 http://127.0.0.1:8080/v1/models)
  [ "$c" = "200" ] && { echo "сервер поднялся за ~$((i*3)) с"; break; }
  sleep 3
done
if ! curl -s -m 5 http://127.0.0.1:8080/v1/models >/dev/null 2>&1; then
  echo "!! не поднялся"; tail -25 /tmp/mlx-lfm25.log; exit 1
fi
echo "  свободно после старта: $(vm_stat | awk '/Pages free/{printf "%.1f ГБ", $3*16384/1073741824}')"
echo

echo "########## декод + префилл (стримингом; у mlx-lm нет /completion и timings) ##########"
cd ~/Projects/SMAB && python3 measure_mlx.py http://127.0.0.1:8080/v1 "$MODEL" 128
echo
echo "=== ГОТОВО: сервер на :8080 остаётся ==="
