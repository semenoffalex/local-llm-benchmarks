#!/bin/bash
# MiniCPM5-2B на СВЕЖЕМ llama.cpp b13004: парсер minicpm + DSpark
set -u
G=/Users/semenoffalex/.cache/huggingface/hub/models--openbmb--MiniCPM5-2B-GGUF/snapshots/8ad02b786ab81e33d465e1c80562640c55ab2877/MiniCPM5-2B-Q8_0.gguf
LS=/Users/semenoffalex/Projects/SMAB/bin/llama-b13004/llama-server

pkill -f "[m]lx_lm.server" 2>/dev/null
pkill -f "[l]lama-server" 2>/dev/null
for i in $(seq 1 30); do
  [ "$(lsof -ti :8080 | wc -l | tr -d ' ')" = "0" ] && break
  sleep 2
done
[ "$(lsof -ti :8080 | wc -l | tr -d ' ')" != "0" ] && { lsof -ti :8080 | xargs -r kill -9; sleep 5; }

echo "… старт llama-server b13004 (MiniCPM5-2B Q8_0)"
"$LS" -m "$G" -c 8192 -ngl 99 -fa on --jinja -np 1 --cache-ram 0 \
      --host 127.0.0.1 --port 8080 > /tmp/llama-minicpm-new.log 2>&1 &
for i in $(seq 1 90); do
  c=$(curl -s -o /dev/null -w '%{http_code}' -m 3 http://127.0.0.1:8080/health)
  [ "$c" = "200" ] && break; sleep 2
done
if ! curl -s -m 5 http://127.0.0.1:8080/v1/models >/dev/null 2>&1; then
  echo "!! не поднялся:"; tail -25 /tmp/llama-minicpm-new.log; exit 1
fi
GOT=$(curl -s http://127.0.0.1:8080/v1/models | python3 -c "import json,sys; print(json.load(sys.stdin)['data'][0]['id'])")
echo "id модели: $GOT"
echo "какой парсер выбрал движок:"; grep -iE "chat format|chat template|parser" /tmp/llama-minicpm-new.log | head -3

cd ~/Projects/SMAB
echo
echo "########## ГЛАВНЫЙ ТЕСТ: парсятся ли вызовы ##########"
python3 - "$GOT" <<'PY'
import json, sys, urllib.request
M = sys.argv[1]
tools = [{"type":"function","function":{"name":"search_flights","description":"Search flights",
    "parameters":{"type":"object","properties":{"origin":{"type":"string"},"destination":{"type":"string"},
    "date":{"type":"string"},"adults":{"type":"integer"}},"required":["origin","destination","date"]}}}]
for label, extra in [("thinking ON", {}), ("enable_thinking=false", {"chat_template_kwargs": {"enable_thinking": False}})]:
    body = {"model": M, "messages":[{"role":"user","content":"查 2026-09-10 北京飞上海的机票，2 位成人。"}],
            "tools": tools, "max_tokens": 400, "temperature": 0}
    body.update(extra)
    req = urllib.request.Request("http://127.0.0.1:8080/v1/chat/completions",
                                 data=json.dumps(body).encode(), headers={"Content-Type":"application/json"})
    try:
        d = json.load(urllib.request.urlopen(req, timeout=900))
        ch = d["choices"][0]; m = ch["message"]
        print(f"{label}: finish={ch.get('finish_reason')} tokens={d.get('usage',{}).get('completion_tokens')}")
        print(f"   tool_calls={json.dumps(m.get('tool_calls'), ensure_ascii=False)[:300]}")
        if not m.get('tool_calls'): print(f"   content={str(m.get('content'))[:200]}")
    except Exception as e:
        print(f"{label}: ОШИБКА {e}")
PY

echo
echo "########## скорость (новый билд) ##########"
python3 measure_decode_long.py http://127.0.0.1:8080/v1 "$GOT"
echo
echo "=== ГОТОВО ==="
