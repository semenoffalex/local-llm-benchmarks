# engines — разборы движков на Apple Silicon

Здесь не результаты бенчмарка, а проверка самих рантаймов: что они умеют, где ломаются и почему.
Цифры качества лежат в [`../smab/`](../smab/), переносимые рецепты — в [`../recipes/`](../recipes/).

| Документ | О чём |
|---|---|
| [`RESULTS.md`](RESULTS.md) | SGLang с MLX-бэкендом на M2: установка без Rust, обход `pyproject`, 31.14 t/s на MiniCPM5-2B (81% шины) против 7.04 t/s у `mlx_lm.server` |
| [`E2B-vs-sglang.md`](E2B-vs-sglang.md) | почему Gemma 4 E2B **не запускается** на SGLang/MLX: `NotImplementedError: MLX runner does not support models with both auxiliary cache state and sliding-window attention layers` |
| [`MISTRALRS.md`](MISTRALRS.md) | mistral.rs 0.9.5: prebuilt-бинарник без Rust и sudo, Gemma 4 работает (96.6%, 40 t/s), MiniCPM5 — вызовы не парсятся (39.3%) |
| [`engine-research-2026-12-04.md`](engine-research-2026-12-04.md) | обзор кандидатов (AX Engine, oMLX, gmlx, Pie, BaseRT) и почему большинство отпало |
| [`minicpm-stacks.md`](minicpm-stacks.md) | сравнение стеков под MiniCPM5: llama.cpp, SGLang/MLX, mlx-lm, mistral.rs, Ollama |
| [`minicpm5-15b-a2.5b.md`](minicpm5-15b-a2.5b.md) | MoE 15B/2.5B active на Metal: почему выжимает только 24% шины и как это проверялось (`-cmoe`, флаги, GGUF-заголовок) |
| [`gemma-4-e2b-text-mixed-4-6bit.md`](gemma-4-e2b-text-mixed-4-6bit.md) | сборка из претрейна (MLX, 4/6 бит, 3.21 ГБ): 39–40% и **0 вызовов инструментов** даже с привитым instruct-шаблоном — точка отсчёта «претрейн против QAT-инструкта» |

## Сводка по пригодности на M2 24 ГБ

| Движок | Gemma 4 E2B | MiniCPM5-2B | Итог |
|---|---|---|---|
| llama.cpp | ✅ 97.6% | ✅ QAT-кванты, парсер `minicpm` с b13000+ | **рабочий выбор** |
| SGLang + MLX | ❌ срыв на sliding-window + aux cache | ✅ 94.6% | только под MiniCPM5 |
| mistral.rs | ✅ 96.6% | ❌ XML-вызовы не парсятся (39.3%) | Gemma-совместим, но медленнее |
| mlx-lm | ❌ | ✅ 95.1%, но 7 t/s | не для агентских циклов |
| Ollama (MLX) | ⚠️ 94.8% (12B), мышление не гасится | — | удобно, но медленно |
| AX Engine | ⚠️ 97.2%, но ломает tool-calling в длинном прогоне (60.8% → 97.2% после повтора) | — | нестабилен, контекст 16K |

## Что проверено про tool-calling в рантаймах

- **llama.cpp** — единственный, кто покрыл 8 из 12 возможностей probe и умеет свой
  `response_format`, SGLang-схемы и `tool_choice: none`.
- **SGLang** нужен для MiniCPM5 не из-за скорости, а из-за парсера: без него XML-вызовы
  не превращаются в `tool_calls` (39.3% против 94.6%).
- **Ollama и AX Engine** не умеют constrained decoding; AX вдобавок не инвалидирует кэш схемы
  инструментов между запросами с разными наборами `tools`.
- Через OpenAI-совместимый эндпоинт Ollama флаг `think: false` игнорируется — мышление гасится
  только нативным API.
