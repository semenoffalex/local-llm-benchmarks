#!/bin/bash
# Свип конфигураций llama.cpp b13004 на MiniCPM5-2B: базовая / без reasoning-preserve / ngram-спекдекод
set -u
G=/Users/semenoffalex/.cache/huggingface/hub/models--openbmb--MiniCPM5-2B-GGUF/snapshots/8ad02b786ab81e33d465e1c80562640c55ab2877/MiniCPM5-2B-Q8_0.gguf
LS=/Users/semenoffalex/Projects/SMAB/bin/llama-b13004/llama-server
cd ~/Projects/SMAB

stop_server() {
  pkill -f "[l]lama-server" 2>/dev/null
  for i in $(seq 1 30); do
    [ "$(lsof -ti :8080 | wc -l | tr -d ' ')" = "0" ] && return
    sleep 2
  done
  lsof -ti :8080 | xargs -r kill -9; sleep 4
}

run_cfg() {
  local name="$1"; shift
  stop_server
  echo
  echo "############################################################"
  echo "### $name   [флаги: ${*:-нет}]"
  echo "############################################################"
  "$LS" -m "$G" -c 8192 -ngl 99 -fa on --jinja -np 1 --cache-ram 0 "$@" \
        --host 127.0.0.1 --port 8080 > "/tmp/llama-sweep-${name}.log" 2>&1 &
  for i in $(seq 1 90); do
    c=$(curl -s -o /dev/null -w '%{http_code}' -m 3 http://127.0.0.1:8080/health)
    [ "$c" = "200" ] && break; sleep 2
  done
  local got
  got=$(curl -s -m 5 http://127.0.0.1:8080/v1/models | python3 -c "import json,sys; print(json.load(sys.stdin)['data'][0]['id'])" 2>/dev/null)
  case "$got" in
    *MiniCPM*|*minicpm*) : ;;
    *) echo "  !! чужая модель '$got' — пропуск"; return ;;
  esac
  python3 measure_decode_long.py http://127.0.0.1:8080/v1 "$got" 2>&1 | grep -E "декод|model="
  # проверим, что вызовы всё ещё парсятся
  python3 - "$got" <<'PY'
import json, sys, urllib.request
tools=[{"type":"function","function":{"name":"search_flights","description":"Search flights",
  "parameters":{"type":"object","properties":{"origin":{"type":"string"},"destination":{"type":"string"}},
  "required":["origin","destination"]}}}]
body={"model":sys.argv[1],"messages":[{"role":"user","content":"查北京飞上海的机票"}],
      "tools":tools,"max_tokens":300,"temperature":0,
      "chat_template_kwargs":{"enable_thinking":False}}
req=urllib.request.Request("http://127.0.0.1:8080/v1/chat/completions",
    data=json.dumps(body).encode(), headers={"Content-Type":"application/json"})
try:
    d=json.load(urllib.request.urlopen(req, timeout=600))
    tc=d["choices"][0]["message"].get("tool_calls")
    print("  вызовы:", "OK" if tc else "НЕТ", (json.dumps(tc, ensure_ascii=False)[:110] if tc else ""))
except Exception as e:
    print("  вызовы: ОШИБКА", e)
PY
}

run_cfg "base"
run_cfg "no-reasoning-preserve" --no-reasoning-preserve
run_cfg "ngram-mod" --spec-type ngram-mod
run_cfg "ngram-simple" --spec-type ngram-simple

echo
echo "=== СВИП ЗАВЕРШЁН ==="
