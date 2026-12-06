#!/bin/bash
# LFM2.5-24B-A2B (UD-Q4_K_XL, 14.88 ГБ) на M2 Air 24 ГБ: запуск + замер декода и префилла
set -u
M=/Users/semenoffalex/.cache/huggingface/hub/models--unsloth--LFM2.5-24B-A2B-GGUF/snapshots/aacc77834f6aa568c93b4dbd6d295059736be98c/LFM2.5-24B-A2B-UD-Q4_K_XL.gguf

pkill -f "[l]lama-server" 2>/dev/null; sleep 6
echo "свободно до старта: $(vm_stat | awk '/Pages free/{printf "%.1f ГБ", $3*16384/1073741824}')  своп: $(sysctl -n vm.swapusage | awk '{print $4}')"

llama-server -m "$M" --alias lfm25 -c 8192 -ngl 99 -fa on --jinja -np 1 --cache-ram 0 \
  --host 127.0.0.1 --port 8080 > /tmp/lfm25.log 2>&1 &

for i in $(seq 1 100); do
  c=$(curl -s -o /dev/null -w '%{http_code}' -m 3 http://127.0.0.1:8080/v1/models)
  [ "$c" = "200" ] && { echo "сервер поднялся за ~$((i*3)) с"; break; }
  sleep 3
done
curl -s -m 5 http://127.0.0.1:8080/v1/models >/dev/null 2>&1 || { echo "!! не поднялся"; tail -20 /tmp/lfm25.log; exit 1; }
echo "  свободно/своп после старта: $(vm_stat | awk '/Pages free/{printf "%.1f ГБ", $3*16384/1073741824}') / $(sysctl -n vm.swapusage | awk '{print $4}')"
echo

echo "########## декод (короткий промпт) ##########"
cd ~/Projects/SMAB && python3 measure_gen.py http://127.0.0.1:8080/v1 lfm25 256 2>&1 | grep -E "TTFT|декод|prompt_tokens"

echo
echo "########## префилл на длинном контексте ##########"
python3 - <<'PY'
import json, urllib.request
filler = "The orchestrator must call the correct tool with correct arguments. "
for words in (150, 400, 800):
    prompt = (filler * (words//10 + 1))[:words*6] + "\nSummarise the above in one sentence."
    body = {"prompt": prompt, "n_predict": 64, "temperature": 0, "cache_prompt": False}
    req = urllib.request.Request("http://127.0.0.1:8080/completion", data=json.dumps(body).encode(),
                                 headers={"Content-Type": "application/json"})
    try:
        r = json.load(urllib.request.urlopen(req, timeout=900))
        t = r.get("timings", {})
        print(f"  промпт {t.get('prompt_n',0):5d} ток: префилл {t.get('prompt_per_second',0):7.1f} t/s | декод {t.get('predicted_per_second',0):6.2f} t/s")
    except Exception as e:
        print("  ошибка:", e)
PY
echo
echo "=== ГОТОВО: сервер на :8080 остаётся ==="
