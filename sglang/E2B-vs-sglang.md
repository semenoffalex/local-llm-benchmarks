# Gemma 4 E2B на SGLang/MLX: НЕ РАБОТАЕТ (проверено, 2026-12-05)

## Что делали
Скачали `unsloth/gemma-4-E2B-it-UD-MLX-4bit` (4.52 ГБ — на 1.9 ГБ больше нашего GGUF 2.62 ГБ:
MLX-кванты не умеют так жать PLE-эмбеддинги), запускали:
```
cd /tmp && SGLANG_USE_MLX=1 python -m sglang.launch_server \
  --model-path models/gemma-4-E2B-UD-MLX-4bit --tool-call-parser gemma4 \
  --disable-decode-cuda-graph --disable-prefill-cuda-graph --port 30000
```

## Блокеры по порядку (каждый следующий открывался после обхода предыдущего)
1. **Мультимодальный процессор.** `AutoProcessor.from_pretrained` тянет video processor →
   нужен `video_preprocessor_config.json` (его нет ни в MLX-репо, ни в оригинале google/gemma-4-E2B-it)
   и `torchcodec` → `libtorchcodec_core4.dylib` требует `libavutil.56`, а в системе ffmpeg 9.1 c `libavutil.61`.
   ОБХОД, который сработал: дописать `"language_model_only": true` в `config.json` модели —
   SGLang (`srt/*/processor.py`, проверка `getattr(config,"language_model_only",False)`) уходит на `AutoTokenizer`
   вместо мм-процессора. (`--language-model-only` в CLI этого НЕ делает.)
2. **Sliding-window KV.** `NotImplementedError: Attention layer 0 declares sliding-window attention but the model
   exposes no per-layer window map`. Причина: SGLang ищет `layer_types` + скалярное окно на ВНУТРЕННЕМ контейнере
   (`model.language_model.model` = Gemma4TextModel), а mlx-lm хранит их в `model.args`. Обход: научить
   `get_layer_window_sizes` (mlx/kv_cache/attention_contract.py) ходить по цепочке обёрток до `Model.args`. Сработало.
3. **Жёсткий предел:**
   ```
   NotImplementedError: MLX runner does not support models with both auxiliary cache state
   and sliding-window attention layers.
   ```
   «Auxiliary cache state» — PLE-эмбеддинги Gemma 4 E2B. Это осознанное ограничение раннера, не конфиг.
   Без реализации поддержки aux-cache+SWA в MLX-раннере E2B туда не заедет.

## Итог
Все локальные правки откачены (клон чист, кроме замены pyproject при установке; патч mlx_lm снят; `language_model_only` убран).
E2B остаётся на llama.cpp: **97.6%, 3.6 мин**. Выигрыш SGLang (4.4x) достаётся только MiniCPM5-2B: **31 t/s, 94.6%, 1.7 мин**.
