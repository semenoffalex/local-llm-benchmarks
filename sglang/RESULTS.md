# SGLang на Apple Silicon (MLX-бэкенд) — ПРОВЕРЕНО ЗАПУСКОМ, 2026-12-05

## Установка (сработала)
```bash
git clone --depth 1 https://github.com/sgl-project/sglang.git
uv venv --python 3.12 .venv-sglang
cd sglang && rm -f python/pyproject.toml && mv python/pyproject_other.toml python/pyproject.toml
SGLANG_BUILD_RUST_EXTS=none uv pip install -p ../.venv-sglang/bin/python -e "python[srt_mps]"
```
- Rust НЕ нужен (`SGLANG_BUILD_RUST_EXTS=none`), полный Xcode НЕ нужен (опциональные Metal-ядра sgl-kernel не собирали).
- Стало: torch 2.13.0, transformers 5.19.0, mlx+mlx-lm, ~1.5 ГБ окружение, ~5 мин.
- ⚠️ **ЛОВУШКА**: клон в `~/Projects/SMAB/sglang` перекрывает пакет `sglang`, если запускать из корня проекта:
  `sglang.__file__ == None` (namespace-пакет), заглушки triton НЕ ставятся →
  `ModuleNotFoundError: No module named 'triton'`. Лечение: запускать из другого cwd (`cd /tmp`).

## Запуск
```bash
cd /tmp && SGLANG_USE_MLX=1 .venv-sglang/bin/python -m sglang.launch_server \
  --model-path models/MiniCPM5-2B-8bit --tool-call-parser minicpm5 \
  --disable-decode-cuda-graph --disable-prefill-cuda-graph --host 127.0.0.1 --port 30000
```
- Без `--tool-call-parser minicpm5` вызовы НЕ парсятся: модель отдаёт `<function name="X"><param name="Y">v</param></function>` сырым текстом.
- С парсером `minicpm5`: `finish=tool_calls`, корректный JSON — и с мышлением, и с `enable_thinking=false`.

## Результаты (те же 8-битные веса, что у mlx_lm)
| Стек | Декод текст | Декод код | SMAB | Время |
|---|---:|---:|---:|---:|
| **SGLang/MLX** | **31.14** | **31.48** | **94.6%** | **1.7 мин** |
| mlx_lm.server | 7.04 | 7.01 | 95.1% | 6.9 мин |
| llama.cpp Q8+DSpark | 15.06 | 17.88 | 94.6% | 3.9 мин |
SGLang в **4.4 раза быстрее mlx_lm.server на тех же весах**; 31.14 t/s × 2.67 ГБ = 83 ГБ/с ≈ **81% шины**.
Значит «MLX compute-bound на этой модели» было ошибкой: тормозил КОНКРЕТНЫЙ рантайм (mlx_lm.server), а не MLX и не модель.

## DSpark на MLX: НЕ РАБОТАЕТ (проверено кодом, не догадкой)
```
ValueError: DSpark speculative decoding only supports CUDA, NPU or XPU device.
  sglang/srt/arg_groups/speculative_hook.py:828 in _handle_dspark
```
Флаг `--speculative-algorithm DSPARK` в CLI есть (Builtins: EAGLE, EAGLE3, NEXTN, STANDALONE, NGRAM, DFLASH, DSPARK, UNO),
но на MPS/MLX падает на валидации в hook'е. Работает только CUDA/NPU/XPU.
