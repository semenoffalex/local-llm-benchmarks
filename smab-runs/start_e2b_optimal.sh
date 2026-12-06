#!/bin/zsh
# Оптимальная конфигурация Gemma 4 E2B на llama.cpp — 97.6% SMAB, ~61 t/s (MTP), 62 с на прогон.
# Проверено 2026-12-06 на M2 24 ГБ. Требует: brew llama.cpp (9690+) или b13004+.
set -u
PORT=${PORT:-8080}
GGUF=~/Projects/SMAB/models/e2b-text/gemma-4-E2B-it-qat-UD-Q4_K_XL.gguf   # 2.62 ГБ, UD-Q4_K_XL, QAT
DRAFT=~/Projects/SMAB/models/e2b-mtp-draft/mtp-gemma-4-E2B-it.gguf       # 59 МБ, MTP-драфт
LS=${LS:-/opt/homebrew/bin/llama-server}

# Бюджет мышления (максимум качества: 99.2% при 256) есть ТОЛЬКО в b13004 — brew 9690 флаг не знает,
# поэтому при REASONING_BUDGET заданном бинарник подменяется. По умолчанию мышление выключено (быстро).
REASON=""
if [ -n "${REASONING_BUDGET:-}" ]; then
  LS=~/Projects/SMAB/bin/llama-b13004/llama-server   # brew 9690 флаг --reasoning не знает
  REASON="--reasoning on --reasoning-budget ${REASONING_BUDGET}"
fi

# MTP отключается через NOMTP=1; n_max=2 быстрее n_max=3 (+8%) — третья позиция драфта принимается плохо
SPEC=""
if [ "${NOMTP:-0}" != "1" ] && [ -f "$DRAFT" ]; then
  SPEC="-md $DRAFT --spec-type draft-mtp --spec-draft-n-max ${NMAX:-2}"
fi


echo "=== останавливаем прочие llama-server (один оркестратор на машине) ==="
pkill -f "[l]lama-server" 2>/dev/null
for i in $(seq 1 30); do
  [ "$(lsof -ti :$PORT | wc -l | tr -d ' ')" = "0" ] && break
  sleep 1
done
[ "$(lsof -ti :$PORT | wc -l | tr -d ' ')" != "0" ] && lsof -ti :$PORT | xargs kill -9 2>/dev/null

# --- САМА КОМАНДА ---
"$LS" \
  -m "$GGUF" \
  --alias gemma-4-e2b \
  -c 8192 \
  -ngl 99 \
  -fa on \
  --jinja \
  -np 1 \
  --cache-ram 0 \
  ${=SPEC} \
  ${=REASON} \
  --host 127.0.0.1 \
  --port "$PORT" \
  > /tmp/llama-e2b.log 2>&1 &
# --------------------

for i in $(seq 1 90); do
  [ "$(curl -s -o /dev/null -w '%{http_code}' -m 3 http://127.0.0.1:$PORT/health)" = "200" ] && break
  sleep 2
done

echo "=== проверка ==="
echo "  health: $(curl -s -o /dev/null -w '%{http_code}' -m 5 http://127.0.0.1:$PORT/health)"
ID=$(curl -s -m 5 http://127.0.0.1:$PORT/v1/models | python3 -c "import json,sys; print(json.load(sys.stdin)['data'][0]['id'])" 2>/dev/null)
case "$ID" in
  *e2b*|*E2B*) echo "  модель: $ID ✓" ;;
  *) echo "  !! отвечает чужая модель: '$ID'"; exit 1 ;;
esac
echo "  память: свободно $(vm_stat | awk '/Pages free/{printf "%.1f ГБ", $3*16384/1073741824}'), $(sysctl -n vm.swapusage)"

echo "=== вызов инструмента с погашенным мышлением (обязательный параметр запроса) ==="
python3 - "$PORT" <<'PY'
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
print(f"  finish={ch.get('finish_reason')} токенов={d['usage']['completion_tokens']} {time.time()-t0:.1f}s")
print(f"  tool_calls: {'OK ' + json.dumps(tc, ensure_ascii=False)[:120] if tc else 'НЕТ'}")
PY
echo "=== ГОТОВО: E2B на :$PORT ==="
