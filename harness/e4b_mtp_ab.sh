#!/bin/zsh
# E4B (UD-Q4_K_XL, non-QAT) decode speed A/B: no-MTP vs MTP n=2 vs n=3, ABBA order
set -u
D=/Users/semenoffalex/LLM/Unsloth/hub/models--unsloth--gemma-4-E4B-it-GGUF/snapshots/bfc15c382204943c3a8fff0c750b94ae2364d7a3
M=$D/gemma-4-E4B-it-UD-Q4_K_XL.gguf
DRAFT=$D/mtp-gemma-4-E4B-it.gguf
OUT=$HOME/Projects/SMAB/runs/e4b-mtp-speed-2026-12-26
mkdir -p $OUT
LOG=$OUT/raw.log
: > $LOG

stop_srv() {
  local pid=$(lsof -ti :8080 2>/dev/null)
  [ -n "$pid" ] && kill $pid 2>/dev/null
  for i in $(seq 1 20); do lsof -ti :8080 >/dev/null 2>&1 || break; sleep 1; done
}

run_cfg() { # $1=label $2=nmax (0 = no MTP)
  local label=$1 nmax=$2
  local extra=()
  if [ "$nmax" != "0" ]; then
    extra=(-md "$DRAFT" --spec-type draft-mtp --spec-draft-n-max $nmax)
  fi
  /opt/homebrew/bin/llama-server -m "$M" --alias gemma-4-e4b -c 8192 -ngl 99 -fa on --jinja -np 1 --cache-ram 0 "${extra[@]}" --host 127.0.0.1 --port 8080 > /tmp/e4b-ab-$label.log 2>&1 &
  for i in $(seq 1 90); do
    [ "$(curl -s -o /dev/null -w '%{http_code}' -m 3 http://127.0.0.1:8080/health)" = "200" ] && break
    sleep 2
  done
  echo "### $label (n_max=$nmax) ###" | tee -a $LOG
  cd $HOME/Projects/SMAB
  for i in 1 2; do
    python3 measure_gen.py http://127.0.0.1:8080/v1 gemma-4-e4b 256 2>&1 | grep -E "TTFT|декод" | tee -a $LOG
  done
  grep "draft acceptance" /tmp/e4b-ab-$label.log | tail -1 | tee -a $LOG
  stop_srv
  sleep 45
}

# ABBA
run_cfg nomtp_1 0
run_cfg n2_1 2
run_cfg n3_1 3
run_cfg n3_2 3
run_cfg n2_2 2
run_cfg nomtp_2 0
echo DONE | tee -a $LOG
