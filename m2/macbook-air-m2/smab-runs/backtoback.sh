#!/bin/zsh
# Back-to-back SMAB: E2B (llama.cpp :8080) vs MiniCPM5-2B (SGLang :30000)
# Один и тот же момент времени, одна и та же температура машины.
set -u
cd ~/Projects/SMAB
export PYTHONPATH=src

run_one() {
  local NAME=$1 PORT=$2 OUT=$3
  local M=$(curl -s -m 5 "http://127.0.0.1:$PORT/v1/models" | python3 -c "import json,sys; print(json.load(sys.stdin)['data'][0]['id'])")
  echo "=== $NAME (:${PORT}) ==="
  echo "  модель: $M"
  local T0=$(date +%s)
  # разогрев: один короткий запрос
  curl -s -m 60 "http://127.0.0.1:$PORT/v1/chat/completions" -H 'Content-Type: application/json' \
    -d "{\"model\":\"$M\",\"messages\":[{\"role\":\"user\",\"content\":\"hi\"}],\"max_tokens\":8,\"chat_template_kwargs\":{\"enable_thinking\":false}}" >/dev/null
  python3 measure_decode_long.py "http://127.0.0.1:$PORT/v1" "$M" 2>&1 | grep -oE "(длинный текст|код) +промпт *[0-9]+ \| TTFT *[0-9.]+ с \(префилл *[0-9.]+ t/s\) \| декод *[0-9.]+ t/s" | sed 's/^/  /'
  local T1=$(date +%s)
  echo "  --- SMAB (мышление off) ---"
  python3 -m smab run --model "$M" --base-url "http://127.0.0.1:$PORT/v1" \
    --tool-format native --schema-variant original --temperature 0 --max-tokens 512 --seed 0 --timeout 900 \
    --extra-body '{"chat_template_kwargs":{"enable_thinking":false}}' \
    --output "runs/$OUT.json" --report "runs/$OUT.md" 2>&1 | grep -E "overall=|arguments=|run_file=" | sed 's/^/  /'
  local T2=$(date +%s)
  python3 - "$OUT" $((T1-T0)) $((T2-T1)) <<'PY'
import json, sys
out, tspeed, tsmab = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
d = json.load(open(f"runs/{out}.json")); r = d["results"]
tok = sum(((c.get("usage") or {}).get("completion_tokens") or 0) for c in r)
print(f"  скорость-замер: {tspeed} с | SMAB: {tsmab} с ({tsmab/60:.1f} мин) | токенов: {tok} | ток/кейс: {tok/len(r):.0f} | эфф {tok/tsmab:.1f} t/s")
PY
}

run_one "Gemma 4 E2B / llama.cpp" 8080 "llamacpp-e2b-backtoback-native"
echo
run_one "MiniCPM5-2B / SGLang-MLX" 30000 "sglang-minicpm5-backtoback-native"
echo "=== ГОТОВО ==="
