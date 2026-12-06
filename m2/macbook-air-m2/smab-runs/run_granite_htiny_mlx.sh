#!/bin/bash
# Granite 4.0 H-Tiny MLX RCO 4.25bpw (4.27 ГБ, MoE-гибрид 1B активных): запуск + замер
set -u
SNAP=/Users/semenoffalex/.cache/huggingface/hub/models--hermitdave--Granite-4.0-H-Tiny-MLX-RCO-4.25bpw/snapshots/a4f27d8bcd3ccccda3638f49e04bd94a44c62593
PY=/opt/miniconda3/envs/mlx_inference/bin

pkill -f "[l]lama-server" 2>/dev/null
pkill -f "[m]lx_lm.server" 2>/dev/null
for i in $(seq 1 30); do
  [ "$(lsof -ti :8080 | wc -l | tr -d ' ')" = "0" ] && break
  sleep 2
done
[ "$(lsof -ti :8080 | wc -l | tr -d ' ')" != "0" ] && { lsof -ti :8080 | xargs -r kill -9; sleep 5; }
echo "порт свободен, слушателей: $(lsof -ti :8080 | wc -l | tr -d ' ')"
echo "память до старта: свободно $(vm_stat | awk '/Pages free/{printf "%.1f ГБ", $3*16384/1073741824}')"

"$PY/mlx_lm.server" --model "$SNAP" --host 127.0.0.1 --port 8080 --log-level WARNING \
  > /tmp/mlx-granite-htiny.log 2>&1 &
for i in $(seq 1 90); do
  c=$(curl -s -o /dev/null -w '%{http_code}' -m 3 http://127.0.0.1:8080/v1/models)
  [ "$c" = "200" ] && break; sleep 2
done
if ! curl -s -m 5 http://127.0.0.1:8080/v1/models >/dev/null 2>&1; then
  echo "!! сервер не поднялся:"; tail -25 /tmp/mlx-granite-htiny.log; exit 1
fi
GOT=$(curl -s http://127.0.0.1:8080/v1/models | python3 -c "import json,sys; print(json.load(sys.stdin)['data'][0]['id'])")
case "$GOT" in
  *a4f27d8bcd3ccccda3638f49e04bd94a44c62593*|*[Gg]ranite*) echo "id модели: $GOT ✓" ;;
  *) echo "!! ЧУЖАЯ МОДЕЛЬ: '$GOT' — замер отменён"; exit 1 ;;
esac
echo "  свободно после старта: $(vm_stat | awk '/Pages free/{printf "%.1f ГБ", $3*16384/1073741824}')"

cd ~/Projects/SMAB
echo
echo "########## декод + префилл (стримингом) ##########"
python3 measure_mlx.py http://127.0.0.1:8080/v1 "$GOT" 192

echo
echo "########## думает ли по умолчанию + гасится ли ##########"
python3 - "$GOT" <<'PY'
import json, sys, urllib.request
M = sys.argv[1]
def ask(extra):
    body = {"model": M, "messages": [{"role": "user", "content": "What is 17*23? Answer briefly."}],
            "max_tokens": 300, "temperature": 0}
    body.update(extra)
    req = urllib.request.Request("http://127.0.0.1:8080/v1/chat/completions",
                                 data=json.dumps(body).encode(),
                                 headers={"Content-Type": "application/json"})
    d = json.load(urllib.request.urlopen(req, timeout=900))
    m = d["choices"][0]["message"]
    r = m.get("reasoning") or m.get("reasoning_content") or ""
    print(f"  tokens={d.get('usage', {}).get('completion_tokens')} | reasoning={(r[:50] or '(нет)')} | content={(m.get('content') or '')[:50]}")
print("  по умолчанию:"); ask({})
print("  enable_thinking=false:"); ask({"chat_template_kwargs": {"enable_thinking": False}})
PY
echo
echo "=== ГОТОВО: сервер на :8080 остаётся ==="
