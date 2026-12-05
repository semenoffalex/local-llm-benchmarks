#!/bin/bash
# Granite 4.2-8B (MLX Q8, 9.34 ГБ): замер в режиме thinking и non-thinking
set -u
SNAP=/Users/semenoffalex/.cache/huggingface/hub/models--ibm-granite--granite-4.2-8b-q8-mlx/snapshots/a60999a162a4799c52a7bd6ec65c780d6138cfcf
PY=/opt/miniconda3/envs/mlx_inference/bin

start() {  # $1=label  дальше доп. флаги сервера
  label="$1"; shift
  pkill -f "[m]lx_lm.server" 2>/dev/null; pkill -f "[l]lama-server" 2>/dev/null
  # КРИТИЧНО: ждать фактического освобождения порта. Иначе старый сервер отвечает
  # на запросы, /v1/models возвращает ЧУЖОЙ id, и все цифры принадлежат другой модели.
  for i in $(seq 1 30); do
    [ "$(lsof -ti :8080 | wc -l | tr -d ' ')" = "0" ] && break
    sleep 2
  done
  if [ "$(lsof -ti :8080 | wc -l | tr -d ' ')" != "0" ]; then
    echo "!! порт :8080 всё ещё занят:"; lsof -ti :8080 | xargs -r ps -o pid=,comm= -p
    pkill -9 -f "[m]lx_lm.server"; sleep 5
  fi
  echo "… старт: $label"
  "$PY/mlx_lm.server" --model "$SNAP" --host 127.0.0.1 --port 8080 --log-level WARNING "$@" \
    > /tmp/mlx-granite.log 2>&1 &
  for i in $(seq 1 120); do
    c=$(curl -s -o /dev/null -w '%{http_code}' -m 3 http://127.0.0.1:8080/v1/models)
    [ "$c" = "200" ] && break; sleep 3
  done
  curl -s -m 5 http://127.0.0.1:8080/v1/models >/dev/null 2>&1 || { echo "!! не поднялся"; tail -20 /tmp/mlx-granite.log; exit 1; }
  # Сверка личности модели: принимаем только Granite, иначе замер бессмыслен
  local got
  got=$(curl -s http://127.0.0.1:8080/v1/models | python3 -c "import json,sys; print(json.load(sys.stdin)['data'][0]['id'])")
  case "$got" in
    *granite*) echo "  id: $got ✓" ;;
    *) echo "!! ОТВЕЧАЕТ ЧУЖАЯ МОДЕЛЬ: $got — замер отменён"; exit 1 ;;
  esac
  echo "  свободно: $(vm_stat | awk '/Pages free/{printf "%.1f ГБ", $3*16384/1073741824}')"
}

cd ~/Projects/SMAB
MID=$(curl -s http://127.0.0.1:8080/v1/models | python3 -c "import json,sys; print(json.load(sys.stdin)['data'][0]['id'])")

start "thinking ON (по умолчанию)"
MID=$(curl -s http://127.0.0.1:8080/v1/models | python3 -c "import json,sys; print(json.load(sys.stdin)['data'][0]['id'])")
echo "  id модели: $MID"
python3 measure_mlx.py http://127.0.0.1:8080/v1 "$MID" 128
echo

start "non-thinking (enable_thinking=false)" --chat-template-args '{"enable_thinking": false}'
echo "  id модели: $(curl -s http://127.0.0.1:8080/v1/models | python3 -c "import json,sys; print(json.load(sys.stdin)['data'][0]['id'])")"
python3 measure_mlx.py http://127.0.0.1:8080/v1 "$MID" 128
echo
echo "=== ГОТОВО: на :8080 остался non-thinking ==="
