#!/bin/bash
# MiniCPM5-2B Q4_K_M (1.56 ГБ) + DSpark-драфт на llama.cpp b13004.
# Сравнение с Q8_0+DSpark (94.6%, 15.06/17.88 t/s, 3.9 мин) в смежном состоянии машины.
set -u
G=/Users/semenoffalex/Projects/SMAB/models/MiniCPM5-2B-Q4/MiniCPM5-2B-Q4_K_M.gguf
D=/Users/semenoffalex/Projects/SMAB/models/MiniCPM5-2B-DSpark-GGUF/MiniCPM5-2.6B-DSpark.gguf
LS=/Users/semenoffalex/Projects/SMAB/bin/llama-b13004/llama-server
E2B=/Users/semenoffalex/.cache/huggingface/hub/models--unsloth--gemma-4-E2B-it-qat-GGUF/snapshots/66a399f68ddd113b06dff02fca9523e55465d11d/gemma-4-E2B-it-qat-UD-Q4_K_XL.gguf
cd ~/Projects/SMAB

stop_all() {
  pkill -f "[l]lama-server" 2>/dev/null
  for i in $(seq 1 30); do
    [ "$(lsof -ti :8080 | wc -l | tr -d ' ')" = "0" ] && return
    sleep 2
  done
  lsof -ti :8080 | xargs -r kill -9; sleep 4
}

wait_up() {
  for i in $(seq 1 120); do
    c=$(curl -s -o /dev/null -w '%{http_code}' -m 3 http://127.0.0.1:8080/health)
    [ "$c" = "200" ] && return 0; sleep 2
  done
  return 1
}

# --- маркер состояния машины: E2B прямо перед экспериментом ---
stop_all
echo "=== маркер состояния: E2B ==="
"$LS" -m "$E2B" -c 8192 -ngl 99 -fa on --jinja -np 1 --cache-ram 0 --host 127.0.0.1 --port 8080 > /tmp/llama-marker.log 2>&1 &
wait_up && python3 measure_gen.py http://127.0.0.1:8080/v1 gemma-4-E2B-it-qat-UD-Q4_K_XL.gguf 192 2>&1 | grep -E "декод" | head -2

# --- Q4_K_M + DSpark ---
stop_all
echo
echo "=== файлы ==="
ls -lL "$G" "$D" | awk '{printf "  %.2f ГБ  %s\n", $5/1e9, $9}'
echo "… старт: Q4_K_M + DSpark (n_max=7)"
"$LS" -m "$G" -md "$D" --spec-type draft-dspark --spec-draft-n-max 7 \
      -c 8192 -ngl 99 -fa on --jinja -np 1 --cache-ram 0 \
      --host 127.0.0.1 --port 8080 > /tmp/llama-q4-dspark.log 2>&1 &
if ! wait_up; then echo "!! не поднялся:"; tail -25 /tmp/llama-q4-dspark.log; exit 1; fi
GOT=$(curl -s http://127.0.0.1:8080/v1/models | python3 -c "import json,sys; print(json.load(sys.stdin)['data'][0]['id'])")
case "$GOT" in
  *Q4_K_M*) echo "  id: Q4_K_M ✓" ;;
  *) echo "  !! чужая модель '$GOT' — отмена"; exit 1 ;;
esac
echo "  свободно: $(vm_stat | awk '/Pages free/{printf "%.2f ГБ", $3*16384/1073741824}')"
grep -iE "draft acceptance|block_size|adding speculative" /tmp/llama-q4-dspark.log | head -3

echo
echo "########## вызовы инструментов ##########"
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
    print("  вызовы:", "OK" if tc else "НЕТ", (json.dumps(tc, ensure_ascii=False)[:150] if tc else ""))
except Exception as e:
    print("  вызовы: ОШИБКА", e)
PY

echo
echo "########## скорость Q4_K_M + DSpark ##########"
python3 measure_decode_long.py http://127.0.0.1:8080/v1 "$GOT"

echo
echo "########## SMAB ##########"
PYTHONPATH=src python3 -m smab probe --model "$GOT" --base-url http://127.0.0.1:8080/v1 2>&1 | tail -3
PYTHONPATH=src python3 -m smab run --model "$GOT" --base-url http://127.0.0.1:8080/v1 \
  --tool-format native --schema-variant original --temperature 0 --max-tokens 512 --seed 0 --timeout 900 \
  --extra-body '{"chat_template_kwargs":{"enable_thinking":false}}' \
  --output runs/llamacpp-minicpm5-2b-q4-dspark-native.json --report runs/llamacpp-minicpm5-2b-q4-dspark-native.md 2>&1 | tail -5
echo
echo "=== ГОТОВО ==="
