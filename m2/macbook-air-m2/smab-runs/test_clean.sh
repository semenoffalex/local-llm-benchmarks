#!/bin/bash
# ЧИСТЫЙ замер: одинаковые условия, паузы на остывание, mmap против --no-mmap
set -u
B26=/Users/semenoffalex/.cache/huggingface/hub/models--unsloth--gemma-4-26B-A4B-it-qat-GGUF/snapshots/02749a7b272109255a4c559a80894d3d9777574c
E2B=/Users/semenoffalex/.cache/huggingface/hub/models--unsloth--gemma-4-E2B-it-qat-GGUF/snapshots/66a399f68ddd113b06dff02fca9523e55465d11d

m() {  # $1=label  $2=alias модели  дальше — команда сервера
  label="$1"; alias="$2"; shift 2
  pkill -f "[l]lama-server" 2>/dev/null
  echo "… пауза 90 с (остывание + разгрузка компрессора)"
  sleep 90
  "$@" > /tmp/srv-clean.log 2>&1 &
  for i in $(seq 1 80); do
    c=$(curl -s -o /dev/null -w '%{http_code}' -m 3 http://127.0.0.1:8080/v1/models)
    [ "$c" = "200" ] && break; sleep 3
  done
  echo "########## $label ##########"
  echo "  компрессор: $(vm_stat | awk '/occupied by compressor/{printf "%.1f ГБ", $5*16384/1073741824}')  своп занято: $(sysctl -n vm.swapusage | awk '{print $6}')"
  cd ~/Projects/SMAB && python3 measure_gen.py http://127.0.0.1:8080/v1 "$alias" 256 2>&1 | grep -E "декод|TTFT"
  echo
}

m "26B + MTP, KV q8_0, mmap по умолчанию" g26 \
  llama-server -m "$B26/gemma-4-26B-A4B-it-qat-UD-Q4_K_XL.gguf" --alias g26 -c 8192 -ngl 99 -fa on \
  -ctk q8_0 --jinja -np 1 --cache-ram 0 --spec-type draft-mtp -md "$B26/mtp-gemma-4-26B-A4B-it.gguf" \
  --host 127.0.0.1 --port 8080

m "26B + MTP, KV q8_0, --no-mmap" g26 \
  llama-server -m "$B26/gemma-4-26B-A4B-it-qat-UD-Q4_K_XL.gguf" --alias g26 -c 8192 -ngl 99 -fa on \
  -ctk q8_0 --jinja -np 1 --no-mmap --cache-ram 0 --spec-type draft-mtp -md "$B26/mtp-gemma-4-26B-A4B-it.gguf" \
  --host 127.0.0.1 --port 8080

m "E2B + MTP, KV f16, mmap по умолчанию" e2b \
  llama-server -m "$E2B/gemma-4-E2B-it-qat-UD-Q4_K_XL.gguf" --alias e2b -c 8192 -ngl 99 -fa on \
  --jinja -np 1 --cache-ram 0 --spec-type draft-mtp -md "$E2B/mtp-gemma-4-E2B-it.gguf" \
  --host 127.0.0.1 --port 8080

echo "=== ГОТОВО ==="
