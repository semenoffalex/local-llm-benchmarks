# benchmarks — Gemma 4 на MacBook Air M2 24GB: сравнение бэкендов

Детерминированный бенчмарк локальных LLM-бэкендов на одной модели (Gemma 4 12B, QAT-семейство, 4-bit) и выбор рабочего бэкенда для агентской платформы Hermes.

**Вердикт (авг 2026)**: связка «помощник + оркестратор» (Gemma 4 12B + Maxima): при контексте ≤16K — **AX Engine** (быстрее всех, лаконичные ответы 35 токенов); универсал на любые контексты — **Ollama + `gemma4:12b-mlx`** (prefill 100+ t/s, MTP). Статья: `habr-post/habr-gemma-backends-2026-08-v2.md`.

## Состав

| Что | Где |
|---|---|
| Харнес (3 навыка × 4 контекста) | `test_gemma_m2.zsh` |
| Сырые прогоны (запросы/ответы/код/вердикты) | `results/<timestamp>/` |
| Статья для Habr + графики | `habr-post/` |
| Генерация графиков | `habr-post/make_charts.R` (R + tidyverse/ggplot2) · единый Rmd: `habr-post/habr-gemma-backends-2026-08.Rmd` (текст+код, рендер: `knitr::knit()` или `rmarkdown::render()`) |
| Полная вики-история кампании | Obsidian: `Gemma 4 M2 Benchmarks.md`, `Llama.cpp Tuning.md` |

## Харнес: `test_gemma_m2.zsh`

Детерминированные тесты трёх навыков через OpenAI-совместимый API, при контекстах 4K/8K/16K/32K (filler до целевого размера, задача в конце промпта):

| Навык | Задача | Проверка |
|---|---|---|
| search | извлечь 10772 из «поисковой выдачи» с числами-приманками | ground truth |
| tools | вызов `get_weather(city=Tokyo, unit=celsius)` | имя + аргументы |
| code | `caesar_shift` — код реально исполняется | 4 кейса + roundtrip |

Детерминизм: `temperature=0`, `seed=42`; из llama.cpp читаются `timings` (gen отдельно от prefill); для бэкендов без timings — пометка «t/s вкл. префилл».

```zsh
./test_gemma_m2.zsh                                    # llama.cpp на :8080
BASE_URL=http://localhost:11434 MODEL=gemma4:12b-mlx ./test_gemma_m2.zsh   # Ollama
MOCK=1 ./test_gemma_m2.zsh                            # самопроверка харнеса на мок-сервере
```

Зависимости: только `curl` + `python3` (jq не нужен). Env: `BASE_URL`, `MODEL`, `CTX_SIZES`, `TIMEOUT`, `MAX_TOKENS`, `CODE_MAX_TOKENS`, `CACHE_PROMPT`, `RUN_SEARCH/RUN_TOOLS/RUN_CODE`, `MOCK`. Коды выхода: 0 — всё PASS, 1 — есть FAIL, 2 — сервер недоступен. Автоопределение обрезки ответа (`finish_reason=length`) и валидация env на старте.

## Результаты (кратко, wall-time search/tools)

| Контекст | llama.cpp | mlx-lm | Ollama+MLX | AX Engine |
|---|---|---|---|---|
| 4K | 1.1 мин | — | — | **0.95 мин** |
| 8K | 2.1 мин | 7.4 мин | — | 2.5 мин |
| 16K | 11.8 мин | 11.2 мин | 6.1 мин | **4.5 мин** |
| 32K | 40.2 мин | 21.0 мин | **11.0 мин** | — (лимит 16K) |

- Префилл: llama.cpp 12–21 t/s · mlx-lm ~25 · AX ~40–65 · **Ollama+MLX ~100+**
- Генерация: llama.cpp 2.6–4.1 t/s · mlx-lm ~2.3 · Ollama+MLX (MTP) ~6–10 на коде
- «MLX сам по себе не быстрее»: весь выигрыш Ollama — MTP + batch-кернелы
- AX Engine (macOS 26+): лучший wall-time ≤16K и лаконичные ответы (35 токенов vs 1337 у Ollama), но контекст зашит в 16K и паки битые (воркараунд: докачка vision-шарда + serve по локальному пути)

## Проверенный конфиг llama.cpp (M2 24GB)

```bash
llama-server -m <model.gguf> -c 65536 -ngl 99 -fa on \
  -ctk q8_0 --jinja -np 1 --no-mmap --cache-ram 0 \
  --host 0.0.0.0 --port 8080
```

Обязательно: `-np 1` (иначе 4 слота × ctx), `--cache-ram 0` (чекпоинты ~10 ГБ → своп), **без** `-ctv` (q8_0 V медленнее FP16 на M2), **без** `--threads-batch 8` (вешает 32K-префилл); `sudo sysctl iogpu.wired_limit_mb=20480` для 32K+.

## Ссылки

- Статья: [`habr-post/habr-gemma-backends-2026-08.md`](habr-post/habr-gemma-backends-2026-08.md) + графики в `habr-post/charts/`
- Вики: `Gemma 4 M2 Benchmarks.md` (прогоны #1–#8, вердикты), `Llama.cpp Tuning.md` (флаги, панель Claude/GPT/Gemini), `Gemma 4 Llama-Server Settings Memo 2026-08-29.md` — в Obsidian-хранилище
- Issue для AX Engine: баг загрузчика vision-шардов (alias-резолвинг) — в репозитории defai-digital/ax-engine
