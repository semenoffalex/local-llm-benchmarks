#!/bin/bash
# Проверка --cpu-moe / --n-cpu-moe на Apple Silicon (unified memory) для 26B A4B
set -u
P=/Users/semenoffalex/.cache/huggingface/hub/models--unsloth--gemma-4-26B-A4B-it-qat-GGUF/snapshots/02749a7b272109255a4c559a80894d3d9777574c
MAIN=$P/gemma-4-26B-A4B-it-qat-UD-Q4_K_XL.gguf
MTP=$P/mtp-gemma-4-26B-A4B-it.gguf
LOG=/tmp/llamacpp-cpumoe.log

one() {
  label="$1"; shift
  pkill -f "[l]lama-server" 2>/dev/null
  sleep 4
  nohup llama-server -m "$MAIN" --alias m -c 8192 -ngl 99 -fa on -ctk q8_0 --jinja -np 1 \
    --no-mmap --cache-ram 0 --host 127.0.0.1 --port 8080 \
    --spec-type draft-mtp -md "$MTP" "$@" > "$LOG" 2>&1 &
  for i in $(seq 1 90); do
    code=$(curl -s -o /dev/null -w '%{http_code}' -m 3 http://127.0.0.1:8080/v1/models)
    if [ "$code" = "200" ]; then break; fi
    sleep 4
  done
  python3 - "$label" <<'PY'
import json, sys, urllib.request
label = sys.argv[1]
body = {"prompt": "Write a detailed technical explanation of how KV caching works in "
                  "transformer inference. Be thorough and use full sentences.",
        "n_predict": 256, "temperature": 0, "cache_prompt": False}
req = urllib.request.Request("http://127.0.0.1:8080/completion",
                             data=json.dumps(body).encode(),
                             headers={"Content-Type": "application/json"})
r = json.load(urllib.request.urlopen(req, timeout=900))
tm = r.get("timings", {})
print(f"{label:34s} декод {tm.get('predicted_per_second',0):6.2f} t/s "
      f"| префилл {tm.get('prompt_per_second',0):6.1f} t/s", flush=True)
PY
}

echo "=== --cpu-moe варианты (26B A4B, M2 Air) ==="
one "1. базовая (эксперты на GPU)" 
one "2. -cmoe (все эксперты на CPU)" -cmoe
one "3. -ncmoe 15 (15 слоёв на CPU)" -ncmoe 15
echo "=== ГОТОВО ==="
