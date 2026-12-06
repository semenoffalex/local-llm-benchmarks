# mistral.rs (Rust, Metal) на Apple Silicon — РАБОТАЕТ (проверено, 2026-12-05)

## Установка (zero-setup, Rust-тулчейн НЕ нужен)
```bash
curl -fsSL https://mistralrs.dev/install.sh -o /tmp/mi.sh
sh /tmp/mi.sh --dry-run    # план: prebuilt binary, Metal, ~/.local/bin, системные файлы не трогает
sh /tmp/mi.sh --yes
```
Версия: **mistralrs 0.9.5**, бинарь в `~/.local/bin/mistralrs` (нужен в PATH).

## Запуск Gemma 4 E2B (GGUF UD-Q4_K_XL)
```bash
mistralrs serve -p 8090 \
  -f <snap>/gemma-4-E2B-it-qat-UD-Q4_K_XL.gguf \
  --mmproj <snap>/mmproj-F16.gguf \
  --max-model-len 4096 --max-seqs 1 --max-prefill-chunk-tokens 512
```
Ловушки:
- **`gemma4` бывает ТОЛЬКО мультимодальным**: `serve text` падает с «GGUF architecture `gemma4` is supported only
  as a multimodal model. Pass its companion projector with `--mmproj`». Проектор `mmproj-F16.gguf` (0.99 ГБ) уже
  лежит в HF-снапшоте рядом с моделью.
- **Порядок флагов**: `-p` — до подкоманды (`mistralrs serve -p 8090 text ...`), иначе «unexpected argument '-p'».
- **Память**: по умолчанию предсказывает ~10 ГБ активаций (max_num_seqs=32, ctx 8192, image 1024²) и не влезает
  в 24 ГБ рядом с другим сервером. Лечится `--max-model-len 4096 --max-seqs 1 --max-prefill-chunk-tokens 512`.
- `--quant ud-q4_k_xl` понимает варианты unsloth (IQ-варианты НЕ грузятся).
- Токенизатор берёт из GGUF; внешний `tokenizer.json` из `google/gemma-4-E2B-it` отвергается (несовпадение vocab) — ожидаемо.

## Результаты (E2B, мышление off, 28 кейсов)
| Движок | Overall | perfect | Время | ток/кейс | декод |
|---|---:|---:|---:|---:|---:|
| llama.cpp 9690 | **97.6%** | 85.7% | **1.3 мин** | 87 | 43.8–49.3 t/s |
| **mistral.rs 0.9.5** | 96.6% | **89.3%** | **1.3 мин** | 88 | 40.0–40.8 t/s |
| SGLang/MLX (MiniCPM5, для сравнения) | 94.6% | 85.7% | 2.2 мин | 80 | 22–30 t/s |

**Вывод:** Rust-движок конкурентоспособен — то же стенное время, декод в пределах 10% от llama.cpp,
вызовы инструментов парсятся из коробки (включая `enable_thinking=false`), 1 пункт Overall уступает llama.cpp,
но даёт больше полностью-верных кейсов (89.3% против 85.7%). Менять оркестратора причин нет, но mistral.rs — рабочая
альтернатива, и он единственный из трёх движков не потребовал ни сборки, ни правок конфигов моделей.

Отдельно: llama.cpp на том же сьюте дал 2.1 мин в 14:20 и 1.3 мин в 15:12 — **стенное время гуляет от состояния
машины сильнее, чем движки друг от друга**; сравнивать только по Overall при равном времени.

## MiniCPM5-2B в mistral.rs — вызовы не парсятся (39.3%)
```bash
mistralrs serve -p 8090 -f <snap>/MiniCPM5-2B-Q8_0.gguf \
  -t <snap>/tokenizer.json --max-model-len 4096 --max-seqs 1 --max-prefill-chunk-tokens 512
```
- Без `-t` падает: «GGUF BPE pre-tokenizer `minicpm5` is not supported for standalone conversion;
  use the original tokenizer.json» — подставляем `tokenizer.json` из `openbmb/MiniCPM5-2B`.
- С ним модель грузится и отвечает, но родной формат `<function name="X"><param name="Y">v</param>` остаётся
  сырым текстом (`finish=stop`, `tool_calls` нет): **SMAB 39.3%** (arguments/planning/recovery/selection = 0),
  то есть ровно как llama.cpp 9690. Переключателя `--tool-call-parser` в mistral.rs нет — парсер выбирается по семейству модели,
  а MiniCPM5 для него просто `llama`.
- Декод: **23.98/23.87 t/s**, префилл 38.5/275.8 t/s, 33 ток/кейс, 0.9 мин. (Раньше здесь стояло «~40 t/s» —
  это была экстраполяция с Gemma 4, а не замер; исправлено по факту.)

**Итог по Rust:** для Gemma 4 — рабочая альтернатива llama.cpp (96.6% против 97.6% при равном времени);
для MiniCPM5 — не спасает, единственный движок с рабочими вызовами остаётся SGLang/MLX.
