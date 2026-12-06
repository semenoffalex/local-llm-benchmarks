#!/bin/bash
# Granite 4.2-8B Q4_K_M (5.35 ГБ) на llama.cpp: запуск + замер декода/префилла
set -u
G=/Users/semenoffalex/.cache/huggingface/hub/models--ibm-granite--granite-4.2-8b-GGUF/snapshots/40810e10af3567962da08f06a982d795f4238bd5/granite-4.2-8b-Q4_K_M.gguf
LS=/opt/homebrew/bin/llama-server

pkill -f "[m]lx_lm.server" 2>/dev/null
pkill -f "[l]lama-server" 2>/dev/null
for i in $(seq 1 30); do
  [ "$(lsof -ti :8080 | wc -l | tr -d ' ')" = "0" ] && break
  sleep 2
done
[ "$(lsof -ti :8080 | wc -l | tr -d ' ')" != "0" ] && { lsof -ti :8080 | xargs -r kill -9; sleep 5; }
echo "порт :8080 свободен, слушателей: $(lsof -ti :8080 | wc -l | tr -d ' ')"
echo "память: свободно $(vm_stat | awk '/Pages free/{printf "%.1f ГБ", $3*16384/1073741824}'), $(sysctl -n vm.swapusage)"

echo "… старт llama-server (Granite 8B Q4_K_M)"
"$LS" -m "$G" -c 8192 -ngl 99 -fa on --jinja -np 1 --cache-ram 0 \
      --host 127.0.0.1 --port 8080 > /tmp/llama-granite8b.log 2>&1 &
for i in $(seq 1 90); do
  c=$(curl -s -o /dev/null -w '%{http_code}' -m 3 http://127.0.0.1:8080/health)
  [ "$c" = "200" ] && break; sleep 2
done

GOT=$(curl -s -m 5 http://127.0.0.1:8080/v1/models | python3 -c "import json,sys; print(json.load(sys.stdin)['data'][0]['id'])" 2>/dev/null)
case "$GOT" in
  *granite-4.2-8b*) echo "id модели: $GOT ✓" ;;
  *) echo "!! ОТВЕЧАЕТ ЧУЖАЯ МОДЕЛЬ: '$GOT' — замер отменён"; tail -15 /tmp/llama-granite8b.log; exit 1 ;;
esac
echo "  свободно после старта: $(vm_stat | awk '/Pages free/{printf "%.1f ГБ", $3*16384/1073741824}')"
grep -E "offloaded|model size|n_ctx " /tmp/llama-granite8b.log | head -3

cd ~/Projects/SMAB
echo
echo "########## чистый декод (timings) ##########"
python3 measure_gen.py http://127.0.0.1:8080/v1 granite-4.2-8b-Q4_K_M.gguf 192 2>&1 | grep -E "TTFT|декод|prompt_tokens" | head -5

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
echo "########## думает ли по умолчанию? ##########"
curl -s -m 600 http://127.0.0.1:8080/v1/chat/completions -H 'Content-Type: application/json' \
  -d '{"model":"granite-4.2-8b-Q4_K_M.gguf","messages":[{"role":"user","content":"What is 17*23? Answer briefly."}],"max_tokens":400,"temperature":0}' \
  | python3 -c "
import json,sys
d=json.load(sys.stdin); m=d['choices'][0]['message']
print('  thinking ON  → completion_tokens:', d.get('usage',{}).get('completion_tokens'), '| reasoning:', (m.get('reasoning_content') or '(нет)')[:60])
"
curl -s -m 600 http://127.0.0.1:8080/v1/chat/completions -H 'Content-Type: application/json' \
  -d '{"model":"granite-4.2-8b-Q4_K_M.gguf","messages":[{"role":"user","content":"What is 17*23? Answer briefly."}],"max_tokens":400,"temperature":0,"chat_template_kwargs":{"enable_thinking":false}}' \
  | python3 -c "
import json,sys
d=json.load(sys.stdin); m=d['choices'][0]['message']
print('  thinking OFF → completion_tokens:', d.get('usage',{}).get('completion_tokens'), '| content:', (m.get('content') or '')[:60])
"
echo
echo "=== ГОТОВО: сервер на :8080 остаётся ==="
