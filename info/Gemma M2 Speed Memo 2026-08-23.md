---
type: memo
source: Google AI Mode share https://share.google/aimode/PHvHxynn546dVBEZv (один вопрос, ~2026-08)
wiki: "[[Llama.cpp Tuning]]"
---

# Gemma M2 Speed Memo 2026-08-23

## Digest

1. **Q: Реально ли получить 30 tok/sec с Gemma 4 12B на Mac M2 24GB?** A (AI Mode): да — стандартный GGUF/llama.cpp даст лишь 15–20 tok/s (потолок памяти 100 GB/s ÷ 8 GB ≈ 12.5 теоретич.); для 30+ предлагается MLX (`mlx-community/gemma-4-12b-it-4bit`) + Multi-Token Prediction (×1.4–2) → заявлено 30–45 tok/s; предупреждение про термотроттлинг fanless Air (−15–20%). Таблица скоростей перенесена в wiki.

## Manual

1. Для скорости на Apple Silicon использовать MLX-веса, не GGUF.
2. Включить спекулятивное декодирование / MTP.
3. Длинная генерация на fanless-устройстве → ожидать троттлинг; активное охлаждение обязательно.

## Timeline

1. Открыт share-снапшот → извлечён полный ответ (вопрос один, без продолжений).
2. Wiki [[Llama.cpp Tuning]] обновлена новым разделом «Gemma 4 12B на Mac M2» + таблица.

## Conflicts

- Цифры MLX 30–45 tok/s из AI Mode **не проверены бенчмарком** и противоречат физике bandwidth-потолка (100 GB/s); в wiki помечены как сомнительные.
