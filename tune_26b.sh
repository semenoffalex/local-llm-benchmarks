#!/bin/bash
# Матрица настроек llama.cpp для MoE 26B A4B: где теряется шина
set -u
P=/Users/semenoffalex/.cache/huggingface/hub/models--unsloth--gemma-4-26B-A4B-it-qat-GGUF/snapshots/02749a7b272109255a4c559a80894d3d9777574c
MAIN=$P/gemma-4-26B-A4B-it-qat-UD-Q4_K_XL.gguf
MTP=$P/mtp-gemma-4-26B-A4B-it.gguf
LOG=/tmp/llamacpp-matrix.log

measure() {
  label="$1"; shift
  pkill -f "[l]lama-server" 2>/dev/null
  sleep 4
  nohup llama-server -m "$MAIN" --alias m -c 8192 -ngl 99 -fa on -ctk q8_0 --jinja -np 1 \
    --no-mmap --cache-ram 0 --host 127.0.0.1 --port 8080 "$@" > "$LOG" 2>&1 &
  ok=0
  for i in $(seq 1 90); do
    code=$(curl -s -o /dev/null -w '%{http_code}' -m 3 http://127.0.0.1:8080/v1/models)
    if [ "$code" = "200" ]; then ok=1; break; fi
    sleep 4
  done
  if [ "$ok" != "1" ]; then echo "$label: СЕРВЕР НЕ ПОДНЯЛСЯ"; tail -3 "$LOG"; return 1; fi
  python3 - "$label" <<'PY'
import json, sys, time, urllib.request
label = sys.argv[1]
body = {"prompt": "Write a detailed technical explanation of how KV caching works in "
                  "transformer inference. Be thorough and use full sentences.",
        "n_predict": 256, "temperature": 0, "cache_prompt": False}
req = urllib.request.Request("http://127.0.0.1:8080/completion",
                             data=json.dumps(body).encode(),
                             headers={"Content-Type": "application/json"})
t0 = time.time()
r = json.load(urllib.request.urlopen(req, timeout=900))
wall = time.time() - t0
tm = r.get("timings", {})
dec = tm.get("predicted_per_second", 0)
pre = tm.get("prompt_per_second", 0)
ntok = tm.get("predicted_n", 0)
print(f"{label:38s} декод {dec:6.2f} t/s | префилл {pre:6.1f} t/s | {ntok} ток | всего {wall:5.1f}s")
PY
}

echo "=== матрица настроек (26B A4B MoE, M2 Air 24GB) ==="
measure "1. MTP n_max=3 (базовая)"        --spec-type draft-mtp -md "$MTP"
measure "2. MTP n_max=6"                  --spec-type draft-mtp -md "$MTP" --spec-draft-n-max 6
measure "3. MTP n_max=10"                 --spec-type draft-mtp -md "$MTP" --spec-draft-n-max 10
measure "4. MTP n_max=6 + mlock"          --spec-type draft-mtp -md "$MTP" --spec-draft-n-max 6 --mlock
measure "5. MTP n_max=6 + KV q8_0/q8_0"   --spec-type draft-mtp -md "$MTP" --spec-draft-n-max 6 -ctv q8_0
measure "6. MTP n_max=6 + threads 4"      --spec-type draft-mtp -md "$MTP" --spec-draft-n-max 6 -t 4
measure "7. без MTP (контроль)"           -ctk q8_0
echo "=== ГОТОВО ==="
