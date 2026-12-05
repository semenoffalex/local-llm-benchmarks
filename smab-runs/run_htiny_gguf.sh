#!/bin/bash
# Granite 4.0 H-Tiny GGUF Q4_K_M (4.23 ГБ, granitehybrid: Mamba-2 + MoE) на llama.cpp
set -u
G=/Users/semenoffalex/.cache/huggingface/hub/models--ibm-granite--granite-4.0-h-tiny-GGUF/snapshots/240a43d5efe7bdcfa4205b0019bb95e4cc6e5315/granite-4.0-h-tiny-Q4_K_M.gguf
LS=/opt/homebrew/bin/llama-server

pkill -f "[m]lx_lm.server" 2>/dev/null
pkill -f "[l]lama-server" 2>/dev/null
for i in $(seq 1 30); do
  [ "$(lsof -ti :8080 | wc -l | tr -d ' ')" = "0" ] && break
  sleep 2
done
[ "$(lsof -ti :8080 | wc -l | tr -d ' ')" != "0" ] && { lsof -ti :8080 | xargs -r kill -9; sleep 5; }
echo "порт свободен, слушателей: $(lsof -ti :8080 | wc -l | tr -d ' ')"
echo "память: свободно $(vm_stat | awk '/Pages free/{printf "%.1f ГБ", $3*16384/1073741824}')"

echo "… старт llama-server (H-Tiny GGUF)"
"$LS" -m "$G" -c 8192 -ngl 99 -fa on --jinja -np 1 --cache-ram 0 \
      --host 127.0.0.1 --port 8080 > /tmp/llama-htiny.log 2>&1 &
for i in $(seq 1 90); do
  c=$(curl -s -o /dev/null -w '%{http_code}' -m 3 http://127.0.0.1:8080/health)
  [ "$c" = "200" ] && break; sleep 2
done
if ! curl -s -m 5 http://127.0.0.1:8080/v1/models >/dev/null 2>&1; then
  echo "!! сервер не поднялся:"; tail -25 /tmp/llama-htiny.log; exit 1
fi
GOT=$(curl -s http://127.0.0.1:8080/v1/models | python3 -c "import json,sys; print(json.load(sys.stdin)['data'][0]['id'])")
case "$GOT" in
  *h-tiny*) echo "id модели: $GOT ✓" ;;
  *) echo "!! ЧУЖАЯ МОДЕЛЬ: '$GOT' — замер отменён"; exit 1 ;;
esac
echo "  свободно после старта: $(vm_stat | awk '/Pages free/{printf "%.1f ГБ", $3*16384/1073741824}')"
grep -iE "error|unsupported|unknown|Mamba|SSM|n_ctx " /tmp/llama-htiny.log | head -5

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
    body = {"prompt": prompt, "n_predict": 48, "temperature": 0, "cache_prompt": False}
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
