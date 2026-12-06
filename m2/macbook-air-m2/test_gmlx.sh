#!/bin/bash
# gmlx (GGUF на MLX-кернелах) vs llama.cpp: 26B A4B, с MTP и без
set -u
P=/Users/semenoffalex/.cache/huggingface/hub/models--unsloth--gemma-4-26B-A4B-it-qat-GGUF/snapshots/02749a7b272109255a4c559a80894d3d9777574c
MAIN=$P/gemma-4-26B-A4B-it-qat-UD-Q4_K_XL.gguf
MTP=$P/mtp-gemma-4-26B-A4B-it.gguf

pkill -f "[l]lama-server" 2>/dev/null
sleep 6

echo "########## gmlx: БЕЗ MTP ##########"
gmlx run "$MAIN" --bench 512 --bench-decode-tokens 256 2>&1 | tail -18

echo
echo "########## gmlx: С MTP-драфтом ##########"
gmlx run "$MAIN" --bench 512 --bench-decode-tokens 256 --draft-gguf "$MTP" 2>&1 | tail -18

echo "=== ГОТОВО ==="
