#!/bin/zsh
# MiniCPM5-15B-A2.5B (MoE 15B/2.5B active) на llama.cpp b13004
# Карточка модели требует: b12847+, --min-p 0 (иначе зацикливание), --jinja
set -u
cd ~/Projects/SMAB
export PYTHONPATH=src
PORT=8085
M=models/MiniCPM5-15B-A2.5B-Q4/MiniCPM5-15B-A2.5B-Q4_K_M.gguf
SERVER=bin/llama-b13004/llama-server
DRAFT=models/MiniCPM5-15B-A2.5B-DSpark-GGUF/MiniCPM5-15B-A2.5B-DSpark.gguf

echo "=== освобождаем память ==="
pkill -f "[s]glang.launch_server" 2>/dev/null
pkill -f "[l]lama-server" 2>/dev/null
pkill -f "[m]istralrs" 2>/dev/null
sleep 5
vm_stat | awk '/Pages free/{printf "  свободно: %.1f ГБ\n", $3*16384/1073741824}'

EXTRA=""
if [ "${1:-}" = "dspark" ] && [ -f "$DRAFT" ]; then
  EXTRA="-md $DRAFT --spec-type draft-dspark --spec-draft-n-max 7"
  echo "  режим: DSpark"
fi

echo "=== старт llama-server (b13004), модель $(basename $M) ==="
$SERVER -m "$M" -a MiniCPM5-15B-A2.5B -c 8192 -ngl 99 -fa on --jinja --min-p 0 \
  -np 1 --cache-ram 0 --host 127.0.0.1 --port $PORT $EXTRA > /tmp/llama-minicpm15b.log 2>&1 &
SPID=$!

for i in $(seq 1 60); do
  c=$(curl -s -o /dev/null -w '%{http_code}' -m 3 http://127.0.0.1:$PORT/health)
  [ "$c" = "200" ] && break
  sleep 3
done
if [ "$c" != "200" ]; then
  echo "  НЕ ПОДНЯЛСЯ (health=$c). Последние строки:"
  grep -iE "error|unknown model architecture|failed" /tmp/llama-minicpm15b.log | tail -5
  exit 1
fi
echo "  health: 200"
grep -oE "(model type|arch|n_expert|n_expert_used|model size *= *[0-9.]+ *MiB|n_ctx *= *[0-9]+)" /tmp/llama-minicpm15b.log | head -6 | sed 's/^/  /'

echo "########## вызовы инструментов ##########"
python3 - <<'PY'
import json, urllib.request, time
BASE="http://127.0.0.1:8085/v1"
m=json.load(urllib.request.urlopen(BASE+"/models", timeout=30))["data"][0]["id"]
tools=[{"type":"function","function":{"name":"search_flights","description":"Search flights",
  "parameters":{"type":"object","properties":{"origin":{"type":"string"},"destination":{"type":"string"},"date":{"type":"string"},"adults":{"type":"integer"}},
  "required":["origin","destination"]}}}]
for label, extra in [("thinking ON", {}), ("thinking OFF", {"chat_template_kwargs":{"enable_thinking":False}})]:
    body={"model":m,"messages":[{"role":"user","content":"查 2026-09-10 北京飞上海的机票"}],
          "tools":tools,"max_tokens":400,"temperature":0}
    body.update(extra)
    req=urllib.request.Request(BASE+"/chat/completions", data=json.dumps(body).encode(), headers={"Content-Type":"application/json"})
    t0=time.time()
    try:
        d=json.load(urllib.request.urlopen(req, timeout=900))
        ch=d["choices"][0]; tc=ch["message"].get("tool_calls")
        print(f"  {label:12s} finish={ch.get('finish_reason')} tokens={d.get('usage',{}).get('completion_tokens')} {time.time()-t0:.1f}s")
        print(f"      {'OK ' + json.dumps(tc, ensure_ascii=False)[:150] if tc else 'НЕТ -> ' + str(ch['message'].get('content'))[:110]}")
    except Exception as e:
        print(f"  {label:12s} ОШИБКА: {e}")
PY

echo "########## скорость ##########"
python3 measure_decode_long.py http://127.0.0.1:$PORT/v1 "$(basename $M)" 2>&1 | grep -oE "(длинный текст|код) +промпт *[0-9]+ \| TTFT *[0-9.]+ с \(префилл *[0-9.]+ t/s\) \| декод *[0-9.]+ t/s" | sed 's/^/  /'

echo "########## SMAB (мышление off) ##########"
T0=$(date +%s)
python3 -m smab run --model "$(basename $M)" --base-url http://127.0.0.1:$PORT/v1 \
  --tool-format native --schema-variant original --temperature 0 --max-tokens 512 --seed 0 --timeout 1800 \
  --extra-body '{"chat_template_kwargs":{"enable_thinking":false}}' \
  --output "runs/llamacpp-minicpm5-15b${1:+-$1}-native.json" \
  --report "runs/llamacpp-minicpm5-15b${1:+-$1}-native.md" 2>&1 | grep -E "overall=|arguments=|run_file=" | sed 's/^/  /'
T1=$(date +%s)
echo "  SMAB: $((T1-T0)) с ($(( (T1-T0)/60 )) мин)"
echo "=== ГОТОВО: сервер на :$PORT остаётся ==="
