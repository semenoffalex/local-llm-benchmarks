#!/bin/zsh
# quick interleaved check: n3 vs noMTP, short runs
set -u
D=/Users/semenoffalex/LLM/Unsloth/hub/models--unsloth--gemma-4-E4B-it-GGUF/snapshots/bfc15c382204943c3a8fff0c750b94ae2364d7a3
M=$D/gemma-4-E4B-it-UD-Q4_K_XL.gguf
DRAFT=$D/mtp-gemma-4-E4B-it.gguf
OUT=$HOME/Projects/SMAB/runs/e4b-mtp-speed-2026-12-26
LOG=$OUT/check-n3.log
: > $LOG
stop_srv() { local p=$(lsof -ti :8080 2>/dev/null); [ -n "$p" ] && kill $p 2>/dev/null; for i in $(seq 1 20); do lsof -ti :8080 >/dev/null 2>&1 || break; sleep 1; done; }
run() {
  local label=$1 nmax=$2
  local extra=()
  [ "$nmax" != "0" ] && extra=(-md "$DRAFT" --spec-type draft-mtp --spec-draft-n-max $nmax)
  /opt/homebrew/bin/llama-server -m "$M" --alias gemma-4-e4b -c 8192 -ngl 99 -fa on --jinja -np 1 --cache-ram 0 "${extra[@]}" --host 127.0.0.1 --port 8080 > /tmp/e4b-chk-$label.log 2>&1 &
  for i in $(seq 1 90); do [ "$(curl -s -o /dev/null -w '%{http_code}' -m 3 http://127.0.0.1:8080/health)" = "200" ] && break; sleep 2; done
  echo "### $label $(date +%H:%M:%S) ###" | tee -a $LOG
  cd $HOME/Projects/SMAB
  for i in 1 2; do python3 measure_gen.py http://127.0.0.1:8080/v1 gemma-4-e4b 256 2>&1 | grep -E "TTFT|декод" | tee -a $LOG; done
  stop_srv; sleep 20
}
run n3_a 3
run nomtp_a 0
run n3_b 3
run nomtp_b 0
echo DONE | tee -a $LOG
