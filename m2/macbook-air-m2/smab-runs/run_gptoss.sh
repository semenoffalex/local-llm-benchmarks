#!/bin/bash
# gpt-oss-20b Q8_0 (12.11 ГБ; эксперты в MXFP4, остальное Q8_0) на llama.cpp
set -u
G=/Users/semenoffalex/.cache/huggingface/hub/models--unsloth--gpt-oss-20b-GGUF/snapshots/d449b42d93e1c2c7bda5312f5c25c8fb91dfa9b4/gpt-oss-20b-Q8_0.gguf
LS=/opt/homebrew/bin/llama-server

pkill -f "[m]lx_lm.server" 2>/dev/null
pkill -f "[l]lama-server" 2>/dev/null
for i in $(seq 1 30); do
  [ "$(lsof -ti :8080 | wc -l | tr -d ' ')" = "0" ] && break
  sleep 2
done
[ "$(lsof -ti :8080 | wc -l | tr -d ' ')" != "0" ] && { lsof -ti :8080 | xargs -r kill -9; sleep 5; }
echo "порт свободен, слушателей: $(lsof -ti :8080 | wc -l | tr -d ' ')"
echo "память ДО старта: свободно $(vm_stat | awk '/Pages free/{printf "%.1f ГБ", $3*16384/1073741824}'), $(sysctl -n vm.swapusage)"

echo "… старт llama-server (gpt-oss-20b Q8_0, 12.11 ГБ)"
"$LS" -m "$G" -c 8192 -ngl 99 -fa on --jinja -np 1 --cache-ram 0 \
      --host 127.0.0.1 --port 8080 > /tmp/llama-gptoss.log 2>&1 &
for i in $(seq 1 120); do
  c=$(curl -s -o /dev/null -w '%{http_code}' -m 3 http://127.0.0.1:8080/health)
  [ "$c" = "200" ] && break; sleep 2
done
if ! curl -s -m 5 http://127.0.0.1:8080/v1/models >/dev/null 2>&1; then
  echo "!! сервер не поднялся:"; tail -25 /tmp/llama-gptoss.log; exit 1
fi
GOT=$(curl -s http://127.0.0.1:8080/v1/models | python3 -c "import json,sys; print(json.load(sys.stdin)['data'][0]['id'])")
case "$GOT" in
  *gpt-oss*|*gpt_oss*) echo "id модели: $GOT ✓" ;;
  *) echo "!! ЧУЖАЯ МОДЕЛЬ: '$GOT' — замер отменён"; exit 1 ;;
esac
echo "  память ПОСЛЕ старта: свободно $(vm_stat | awk '/Pages free/{printf "%.1f ГБ", $3*16384/1073741824}'), $(sysctl -n vm.swapusage)"
grep -iE "error|unsupported|harmony|n_ctx " /tmp/llama-gptoss.log | head -4

cd ~/Projects/SMAB
echo
echo "########## декод (длинная генерация, сверка по usage) ##########"
python3 measure_decode_long.py http://127.0.0.1:8080/v1 "$GOT"

echo
echo "########## префилл на трёх длинах ##########"
python3 - <<'PY'
import json, urllib.request
filler = "The orchestrator must call the correct tool with correct arguments. "
for words in (150, 400, 800):
    prompt = (filler * (words//10 + 2))[:words*6] + "\nSummarise the above in one sentence."
    body = {"prompt": prompt, "n_predict": 64, "temperature": 0, "cache_prompt": False}
    req = urllib.request.Request("http://127.0.0.1:8080/completion",
                                 data=json.dumps(body).encode(),
                                 headers={"Content-Type": "application/json"})
    try:
        r = json.load(urllib.request.urlopen(req, timeout=1800))
        t = r.get("timings", {})
        print(f"  промпт {t.get('prompt_n',0):5d} ток | префилл {t.get('prompt_per_second',0):7.1f} t/s | декод {t.get('predicted_per_second',0):6.2f} t/s ({t.get('predicted_n',0)} ток)")
    except Exception as e:
        print("  ошибка:", e)
PY

echo
echo "########## режим размышлений (по умолчанию / low / выключен) ##########"
python3 - "$GOT" <<'PY'
import json, sys, urllib.request
M = sys.argv[1]
def ask(label, extra):
    body = {"model": M, "messages": [{"role": "user", "content": "What is 17*23? Answer briefly."}],
            "max_tokens": 400, "temperature": 0}
    body.update(extra)
    req = urllib.request.Request("http://127.0.0.1:8080/v1/chat/completions",
                                 data=json.dumps(body).encode(),
                                 headers={"Content-Type": "application/json"})
    try:
        d = json.load(urllib.request.urlopen(req, timeout=1200))
        m = d["choices"][0]["message"]
        r = m.get("reasoning_content") or m.get("reasoning") or ""
        print(f"  {label:26s} tokens={str(d.get('usage', {}).get('completion_tokens')):4s} reasoning={(r[:40] or '(нет)')!r} content={(m.get('content') or '')[:40]!r}")
    except Exception as e:
        print(f"  {label:26s} ОШИБКА: {e}")
ask("по умолчанию", {})
ask("reasoning_effort=low", {"chat_template_kwargs": {"reasoning_effort": "low"}})
ask("enable_thinking=false", {"chat_template_kwargs": {"enable_thinking": False}})
PY
echo
echo "=== ГОТОВО: сервер на :8080 остаётся ==="
