#!/bin/bash
# MiniCPM5-2B оригинал (bf16 5.03 ГБ) через mlx_lm.server: парсинг инструментов + скорость
set -u
SNAP=/Users/semenoffalex/.cache/huggingface/hub/models--openbmb--MiniCPM5-2B/snapshots/42433e90dad95123ab87729fd7011e7110629556
PY=/opt/miniconda3/envs/mlx_inference/bin

pkill -f "[l]lama-server" 2>/dev/null
pkill -f "[m]lx_lm.server" 2>/dev/null
for i in $(seq 1 30); do
  [ "$(lsof -ti :8080 | wc -l | tr -d ' ')" = "0" ] && break
  sleep 2
done
[ "$(lsof -ti :8080 | wc -l | tr -d ' ')" != "0" ] && { lsof -ti :8080 | xargs -r kill -9; sleep 5; }
echo "порт свободен. память: свободно $(vm_stat | awk '/Pages free/{printf "%.1f ГБ", $3*16384/1073741824}'), $(sysctl -n vm.swapusage)"

"$PY/mlx_lm.server" --model "$SNAP" --host 127.0.0.1 --port 8080 --log-level WARNING \
  > /tmp/mlx-minicpm.log 2>&1 &
for i in $(seq 1 120); do
  c=$(curl -s -o /dev/null -w '%{http_code}' -m 3 http://127.0.0.1:8080/v1/models)
  [ "$c" = "200" ] && break; sleep 2
done
if ! curl -s -m 5 http://127.0.0.1:8080/v1/models >/dev/null 2>&1; then
  echo "!! сервер не поднялся:"; tail -25 /tmp/mlx-minicpm.log; exit 1
fi
GOT=$(curl -s http://127.0.0.1:8080/v1/models | python3 -c "import json,sys; print(json.load(sys.stdin)['data'][0]['id'])")
echo "id модели: $GOT"
echo "память после старта: свободно $(vm_stat | awk '/Pages free/{printf "%.1f ГБ", $3*16384/1073741824}')"

cd ~/Projects/SMAB
echo
echo "########## ГЛАВНЫЙ ТЕСТ: парсятся ли вызовы инструментов ##########"
python3 - "$GOT" <<'PY'
import json, sys, urllib.request
M = sys.argv[1]
tools = [{"type":"function","function":{"name":"search_flights","description":"Search flights",
    "parameters":{"type":"object","properties":{"origin":{"type":"string"},"destination":{"type":"string"},
    "date":{"type":"string"},"adults":{"type":"integer"}},"required":["origin","destination","date"]}}}]
def ask(label, extra):
    body = {"model": M, "messages":[{"role":"user","content":"查 2026-09-10 北京飞上海的机票，2 位成人。"}],
            "tools": tools, "max_tokens": 400, "temperature": 0}
    body.update(extra)
    req = urllib.request.Request("http://127.0.0.1:8080/v1/chat/completions",
                                 data=json.dumps(body).encode(), headers={"Content-Type":"application/json"})
    try:
        d = json.load(urllib.request.urlopen(req, timeout=1800))
        ch = d["choices"][0]; m = ch["message"]
        tc = m.get("tool_calls")
        print(f"{label}: finish={ch.get('finish_reason')} tokens={d.get('usage',{}).get('completion_tokens')}")
        print(f"   tool_calls={json.dumps(tc, ensure_ascii=False)[:320]}")
        if not tc:
            print(f"   content={str(m.get('content'))[:250]}")
    except Exception as e:
        print(f"{label}: ОШИБКА {e}")
ask("по умолчанию", {})
ask("enable_thinking=false", {"chat_template_kwargs": {"enable_thinking": False}})
PY

echo
echo "########## скорость (bf16) ##########"
python3 measure_decode_long.py http://127.0.0.1:8080/v1 "$GOT"
echo
echo "=== ГОТОВО: сервер на :8080 остаётся ==="
