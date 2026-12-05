#!/bin/bash
# Granite 4.2-3B Q4_K_M на llama.cpp: запуск + замер (правила из скилла)
set -u
G=/Users/semenoffalex/.cache/huggingface/hub/models--ibm-granite--granite-4.2-3b-GGUF/snapshots/c40945d71cd90f249a56985e8155551a9188dc30/granite-4.2-3b-Q4_K_M.gguf
LS=$(command -v llama-server || echo /opt/homebrew/bin/llama-server)

# 1) снять все прежние серверы и ДОЖДАТЬСЯ освобождения порта
pkill -f "[m]lx_lm.server" 2>/dev/null
pkill -f "[l]lama-server" 2>/dev/null
for i in $(seq 1 30); do
  [ "$(lsof -ti :8080 | wc -l | tr -d ' ')" = "0" ] && break
  sleep 2
done
if [ "$(lsof -ti :8080 | wc -l | tr -d ' ')" != "0" ]; then
  echo "!! порт занят, добиваю:"; lsof -ti :8080 | xargs -r kill -9; sleep 5
fi
echo "порт :8080 свободен, слушателей: $(lsof -ti :8080 | wc -l | tr -d ' ')"
echo "память: свободно $(vm_stat | awk '/Pages free/{printf "%.1f ГБ", $3*16384/1073741824}'), $(sysctl -n vm.swapusage)"

# 2) старт: KV по умолчанию f16 (правило — не ниже q8), без спекулятивного драфта
echo "… старт llama-server"
"$LS" -m "$G" -c 8192 -ngl 99 -fa on --jinja -np 1 --cache-ram 0 \
      --host 127.0.0.1 --port 8080 > /tmp/llama-granite3b.log 2>&1 &
for i in $(seq 1 90); do
  c=$(curl -s -o /dev/null -w '%{http_code}' -m 3 http://127.0.0.1:8080/health)
  [ "$c" = "200" ] && break; sleep 2
done

# 3) ЛИЧНОСТЬ модели: только granite
GOT=$(curl -s -m 5 http://127.0.0.1:8080/v1/models | python3 -c "import json,sys; print(json.load(sys.stdin)['data'][0]['id'])" 2>/dev/null)
case "$GOT" in
  *granite*) echo "id модели: $GOT ✓" ;;
  *) echo "!! ОТВЕЧАЕТ ЧУЖАЯ МОДЕЛЬ: '$GOT' — замер отменён"; tail -15 /tmp/llama-granite3b.log; exit 1 ;;
esac
echo "  свободно после старта: $(vm_stat | awk '/Pages free/{printf "%.1f ГБ", $3*16384/1073741824}')"
grep -E "offloaded|model size|n_ctx" /tmp/llama-granite3b.log | head -4

# 4) замер декода: llama.cpp отдаёт timings
echo
echo "########## чистый декод (timings) ##########"
cd ~/Projects/SMAB
python3 measure_gen.py http://127.0.0.1:8080/v1 granite-4.2-3b-Q4_K_M.gguf 256 2>&1 | grep -E "TTFT|декод|prompt_tokens|finish|reasoning|Error|error" | head -8

# 5) префилл на длинном контексте
echo
echo "########## префилл на трёх длинах ##########"
python3 - <<'PY'
import json, urllib.request
filler = "The orchestrator must call the correct tool with correct arguments. "
for words in (150, 400, 800):
    prompt = (filler * (words//10 + 2))[:words*6] + "\nSummarise the above in one sentence."
    body = {"prompt": prompt, "n_predict": 32, "temperature": 0, "cache_prompt": False}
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
echo "=== ГОТОВО: сервер на :8080 остаётся ==="
