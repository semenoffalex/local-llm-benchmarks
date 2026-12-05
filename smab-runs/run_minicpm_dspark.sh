#!/bin/bash
# MiniCPM5-2B + DSpark-драфт (5 слоёв, 323.8M, 7 токенов за проход) на llama.cpp b13004
set -u
G=/Users/semenoffalex/.cache/huggingface/hub/models--openbmb--MiniCPM5-2B-GGUF/snapshots/8ad02b786ab81e33d465e1c80562640c55ab2877/MiniCPM5-2B-Q8_0.gguf
D=/Users/semenoffalex/Projects/SMAB/models/MiniCPM5-2B-DSpark-GGUF/MiniCPM5-2.6B-DSpark.gguf
LS=/Users/semenoffalex/Projects/SMAB/bin/llama-b13004/llama-server

pkill -f "[l]lama-server" 2>/dev/null
for i in $(seq 1 30); do
  [ "$(lsof -ti :8080 | wc -l | tr -d ' ')" = "0" ] && break; sleep 2
done
[ "$(lsof -ti :8080 | wc -l | tr -d ' ')" != "0" ] && { lsof -ti :8080 | xargs -r kill -9; sleep 4; }

echo "=== файлы ==="
ls -lL "$G" "$D" | awk '{printf "  %.2f ГБ  %s\n", $5/1e9, $9}'
echo "  память до старта: свободно $(vm_stat | awk '/Pages free/{printf "%.2f ГБ", $3*16384/1073741824}')"

echo "… старт: цель + DSpark-драфт, --spec-type draft-dspark"
"$LS" -m "$G" -md "$D" --spec-type draft-dspark --spec-draft-n-max 7 \
      -c 8192 -ngl 99 -fa on --jinja -np 1 --cache-ram 0 \
      --host 127.0.0.1 --port 8080 > /tmp/llama-dspark.log 2>&1 &
for i in $(seq 1 120); do
  c=$(curl -s -o /dev/null -w '%{http_code}' -m 3 http://127.0.0.1:8080/health)
  [ "$c" = "200" ] && break; sleep 2
done
if ! curl -s -m 5 http://127.0.0.1:8080/v1/models >/dev/null 2>&1; then
  echo "!! НЕ ПОДНЯЛСЯ:"; tail -30 /tmp/llama-dspark.log; exit 1
fi
GOT=$(curl -s http://127.0.0.1:8080/v1/models | python3 -c "import json,sys; print(json.load(sys.stdin)['data'][0]['id'])")
echo "id: $GOT"
echo "  память после старта: свободно $(vm_stat | awk '/Pages free/{printf "%.2f ГБ", $3*16384/1073741824}')"
echo "=== что в логе про драфт ==="
grep -iE "dspark|draft|spec" /tmp/llama-dspark.log | head -6

cd ~/Projects/SMAB
echo
echo "########## вызовы инструментов всё ещё парсятся? ##########"
python3 - "$GOT" <<'PY'
import json, sys, urllib.request
tools=[{"type":"function","function":{"name":"search_flights","description":"Search flights",
  "parameters":{"type":"object","properties":{"origin":{"type":"string"},"destination":{"type":"string"},"date":{"type":"string"}},
  "required":["origin","destination"]}}}]
body={"model":sys.argv[1],"messages":[{"role":"user","content":"查 2026-09-10 北京飞上海的机票"}],
      "tools":tools,"max_tokens":300,"temperature":0,"chat_template_kwargs":{"enable_thinking":False}}
req=urllib.request.Request("http://127.0.0.1:8080/v1/chat/completions",
    data=json.dumps(body).encode(), headers={"Content-Type":"application/json"})
try:
    d=json.load(urllib.request.urlopen(req, timeout=600))
    tc=d["choices"][0]["message"].get("tool_calls")
    print("  вызовы:", "OK" if tc else "НЕТ", (json.dumps(tc, ensure_ascii=False)[:160] if tc else ""))
except Exception as e:
    print("  вызовы: ОШИБКА", e)
PY

echo
echo "########## скорость с DSpark ##########"
python3 measure_decode_long.py http://127.0.0.1:8080/v1 "$GOT"

echo
echo "########## SMAB ##########"
PYTHONPATH=src python3 -m smab probe --model "$GOT" --base-url http://127.0.0.1:8080/v1 2>&1 | tail -3
PYTHONPATH=src python3 -m smab run --model "$GOT" --base-url http://127.0.0.1:8080/v1 \
  --tool-format native --schema-variant original --temperature 0 --max-tokens 512 --seed 0 --timeout 900 \
  --extra-body '{"chat_template_kwargs":{"enable_thinking":false}}' \
  --output runs/llamacpp-minicpm5-2b-dspark-native.json --report runs/llamacpp-minicpm5-2b-dspark-native.md 2>&1 | tail -5
echo
echo "=== ГОТОВО ==="
