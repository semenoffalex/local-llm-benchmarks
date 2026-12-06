#!/bin/zsh
# Не-QAT Gemma 4 E2B: качество на SMAB + проверка MTP-драфта для llama.cpp.
set -u
cd ~/Projects/SMAB
export PYTHONPATH=src
M=models/e2b-nonqat/gemma-4-E2B-it-UD-Q4_K_XL.gguf
DRAFT=models/e2b-mtp-draft/mtp-gemma-4-E2B-it.gguf
LS=/opt/homebrew/bin/llama-server

stop_all() {
  pkill -f "[l]lama-server" 2>/dev/null
  pkill -f "[o]llama serve" 2>/dev/null
  for i in $(seq 1 20); do [ "$(pgrep -f '[l]lama-server|[o]llama serve' | wc -l | tr -d ' ')" = "0" ] && break; sleep 1; done
  sleep 4
}
wait_health() {
  for i in $(seq 1 90); do
    [ "$(curl -s -o /dev/null -w '%{http_code}' -m 3 http://127.0.0.1:$1/health)" = "200" ] && return 0
    sleep 2
  done
  return 1
}
tools_test() {
  python3 - "$1" <<'PY'
import json, sys, time, urllib.request
BASE=f"http://127.0.0.1:{sys.argv[1]}/v1"
m=json.load(urllib.request.urlopen(BASE+"/models", timeout=30))["data"][0]["id"]
tools=[{"type":"function","function":{"name":"search_flights","description":"Search flights",
  "parameters":{"type":"object","properties":{"origin":{"type":"string"},"destination":{"type":"string"},"date":{"type":"string"}},
  "required":["origin","destination"]}}}]
body={"model":m,"messages":[{"role":"user","content":"查 2026-09-10 北京飞上海的机票"}],"tools":tools,
      "max_tokens":400,"temperature":0,"chat_template_kwargs":{"enable_thinking":False}}
req=urllib.request.Request(BASE+"/chat/completions", data=json.dumps(body).encode(), headers={"Content-Type":"application/json"})
t0=time.time(); d=json.load(urllib.request.urlopen(req, timeout=600)); ch=d["choices"][0]
tc=ch["message"].get("tool_calls")
print(f"    вызов: finish={ch.get('finish_reason')} токенов={d['usage']['completion_tokens']} {time.time()-t0:.1f}s -> {'OK' if tc else 'НЕТ ' + str(ch['message'].get('content'))[:80]}")
PY
}
measure() {
  for i in 1 2; do
    printf "    замер %s: " $i
    python3 measure_decode_long.py "http://127.0.0.1:$1/v1" x 2>&1 | grep -oE "декод *[0-9.]+ t/s" | tr '\n' ' '; echo
  done
}
smab_run() { # $1=tag  $2=label
  local T0=$(date +%s)
  python3 -m smab run --model "$2" --base-url http://127.0.0.1:8080/v1 \
    --tool-format native --schema-variant original --temperature 0 --max-tokens 512 --seed 0 --timeout 1800 \
    --extra-body '{"chat_template_kwargs":{"enable_thinking":false}}' \
    --output "runs/llamacpp-e2b-$1-native.json" --report "runs/llamacpp-e2b-$1-native.md" 2>&1 \
    | grep -E "overall=|arguments=|run_file=" | sed 's/^/    /'
  echo "    время SMAB: $(( $(date +%s)-T0 )) с"
}

echo "########## НЕ-QAT E2B (3.18 ГБ, vs QAT 2.62 ГБ) ##########"
stop_all
$LS -m "$M" --alias gemma-4-e2b-nonqat -c 8192 -ngl 99 -fa on --jinja -np 1 --cache-ram 0 \
    --host 127.0.0.1 --port 8080 > /tmp/llama-e2b-nonqat.log 2>&1 &
wait_health 8080 || { echo "  НЕ ПОДНЯЛСЯ"; tail -5 /tmp/llama-e2b-nonqat.log; exit 1; }
echo "  health ok"; tools_test 8080
echo "  скорость:"; measure 8080
echo "  SMAB:"; smab_run nonqat gemma-4-e2b-nonqat

echo
echo "########## НЕ-QAT + MTP-драфт (59 МБ) ##########"
stop_all
$LS -m "$M" --alias gemma-4-e2b-nonqat -c 8192 -ngl 99 -fa on --jinja -np 1 --cache-ram 0 \
    -md "$DRAFT" --spec-type draft-mtp --spec-draft-n-max 3 \
    --host 127.0.0.1 --port 8080 > /tmp/llama-e2b-nonqat-mtp.log 2>&1 &
if wait_health 8080; then
  echo "  health ok"
  grep -oiE "speculativ[^,\"]{0,70}|draft[^,\"]{0,50}" /tmp/llama-e2b-nonqat-mtp.log | head -3 | sed 's/^/    /'
  echo "  скорость:"; measure 8080
  echo "  SMAB:"; smab_run nonqat-mtp gemma-4-e2b-nonqat
else
  echo "  MTP не поднялся:"; grep -iE "error|mtp|draft" /tmp/llama-e2b-nonqat-mtp.log | tail -5 | sed 's/^/    /'
fi

echo
echo "=== ГОТОВО. Логи: /tmp/llama-e2b-nonqat*.log ==="
