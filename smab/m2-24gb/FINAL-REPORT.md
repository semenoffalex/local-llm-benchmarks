# Финальный технический отчёт: выбор локального оркестратора для Hermes на MacBook Air M2 24 ГБ

Дата: 2026-12-06 · Железо: MacBook Air M2, 24 ГБ unified memory, ~102 ГБ/с шины, безвентиляторный
Бенчмарк: [SMAB](https://github.com/CacinieP/SMAB) (28 эпизодов) · Все замеры — этой машине

---

## 1. Executive summary

**Задача.** Найти пару «модель + движок», которая лучше всего выполняет роль локального оркестратора
Hermes (вызовы инструментов, планирование, восстановление после ошибок) при жёстких 24 ГБ общей памяти.

**Победитель: Gemma 4 E2B (QAT, UD-Q4_K_XL) на llama.cpp с MTP-драфтом.**

| Конфигурация | Overall | perfect | декод | SMAB |
|---|---:|---:|---:|---:|
| **E2B QAT + MTP `n_max=2`, мышление off** | **97.6%** | 85.7% | **61.2 t/s** | **56 с** |
| E2B QAT + MTP, бюджет мышления 256 | **99.2%** ← максимум качества | **92.9%** | — | 599 с |
| E2B QAT, мышление без ограничения | 98.8% | 89.3% | — | 8–13 мин |

**Пять главных выводов:**

1. **Потолок задаёт шина, а не процессор.** При ~102 ГБ/с модель на 2.6 ГБ теоретически не может дать
   больше ~39 t/s без спекуляции. Всё, что выше, достигнуто только спекулятивным декодированием.
2. **Самый дешёвый выигрыш — файл на 59 МБ.** В репозитории квантов лежит `mtp-gemma-4-E2B-it.gguf`,
   штатный MTP-драфт для llama.cpp: **+16% декода** при побитово том же качестве (+8% от глубины `n_max` 3→2).
3. **Бюджет мышления — сильнейший рычаг качества.** `--reasoning-budget 256` дал **99.2%** — лучший
   результат за всю кампанию, при том что токенов на кейс он тратит *меньше* (`470`), чем неограниченное
   мышление (`496`). Ограничение не удорожает прогон, а обрезает бесполезные размышления.
4. **Размер модели не компенсирует плохой рантайм.** MiniCPM5-15B-A2.5B (MoE 15B/2.5B active) проиграла
   E2B в обоих режимах мышления (96.9% / 97.0%) при 4–8× времени: на Metal сбор экспертов выжимает лишь
   **24% шины** против 77–81% у dense-моделей.
5. **Маркетинговые ускорения не переносятся между железом.** Ollama с MLX+MTP обещает «до 90% быстрее»
   и на M2 не даёт ничего (17–23 t/s): nvfp4 без аппаратной поддержки, 7.5 ГБ весов вместо 2.62 ГБ,
   префилл в 1.6× хуже. Тот же механизм, взятый напрямую в llama.cpp с 59-МБ драфтом, даёт честные +16%.

**Побочный результат:** перепроверены и опровергнуты три «народных» рецепта (не-QAT лучше QAT, DSpark на
Apple, `--n-cpu-moe` для MoE на unified memory) и подтверждены два (карточка MiniCPM5 рекомендует SGLang
для tool-calling; `-ctv` вредит на M2).

---

## 2. Модели и движки

### Движки

| Движок | Версия | Как ставился | Ссылка |
|---|---|---|---|
| llama.cpp (brew) | 9690 (`0843245cb`) | `brew install llama.cpp` | https://github.com/ggml-org/llama.cpp |
| llama.cpp (nightly) | 1.1.1-dev, build **13004** (`a105b1924`) | скачивание релиза | https://github.com/ggml-org/llama.cpp |
| SGLang (MLX-бэкенд) | commit `3571abd` (2026-12-05) | `uv pip install -e "python[srt_mps]"` | https://github.com/sgl-project/sglang |
| mistral.rs | 0.9.5 | `sh install.sh --yes` (prebuilt, Rust не нужен) | https://github.com/EricLBuehler/mistral.rs |
| Ollama | 0.32.15 | приложение для macOS | https://github.com/ollama/ollama |
| mlx-lm | 0.32.2 (transformers 5.19.0) | через venv SGLang | https://github.com/ml-explore/mlx-lm |
| MLX | в составе mlx-lm | — | https://github.com/ml-explore/mlx |
| AX Engine | — | сторонний | https://github.com/defai-digital/ax-engine |

### Модели

| Модель | Формат / размер | Overall | Ссылка |
|---|---|---:|---|
| **Gemma 4 E2B QAT UD-Q4_K_XL** | GGUF QAT, 2.62 ГБ | **97.6 / 99.2%** | https://huggingface.co/unsloth/gemma-4-E2B-it-qat-GGUF |
| Gemma 4 E2B UD-Q4_K_XL (не-QAT) | GGUF, 3.18 ГБ | 93.1% | https://huggingface.co/unsloth/gemma-4-E2B-it-GGUF |
| MTP-драфт Gemma 4 E2B | GGUF, **59 МБ** | — (ускоритель) | тот же репозиторий, файл `mtp-gemma-4-E2B-it.gguf` |
| Gemma 4 E4B | GGUF | 98.5% | https://huggingface.co/unsloth/gemma-4-E4B-it-GGUF |
| Gemma 4 26B-A4B / 12B / 12B-MTP | GGUF / MLX | 97.6 / 94.8–94.9 / 97.2% | linear `unsloth/gemma-4-*`, `mlx-community/*` |
| MiniCPM5-2B | safetensors 5.03 ГБ / GGUF Q8 / 8-bit | 39.3–95.1% | https://huggingface.co/openbmb/MiniCPM5-2B |
| MiniCPM5-2B GGUF | Q8_0 / Q4 | 94.6 / 87.4% | https://huggingface.co/openbmb/MiniCPM5-2B-GGUF |
| MiniCPM5-2B-DSpark | safetensors, 0.65 ГБ | — (драфт) | https://huggingface.co/openbmb/MiniCPM5-2B-DSpark |
| **MiniCPM5-15B-A2.5B** (MoE) | GGUF Q4_K_M, **9.12 ГБ** | 96.9 / 97.0% | https://huggingface.co/openbmb/MiniCPM5-15B-A2.5B-GGUF |
| MiniCPM5-15B-A2.5B-DSpark | GGUF, 0.86 ГБ | — (не проверен) | тот же репозиторий, `-DSpark-GGUF` |
| Granite 4.2-8B / 3B / H-Tiny | GGUF / MLX | 97.8 / 95.8 / 87–89% | `ibm-granite/*` |
| LFM2.5 / LFM2.5-24B-A2B | GGUF / MLX | 94.7 / 96.2% | `LiquidAI/*` |
| gpt-oss-20B | GGUF Q8_0, 12.11 ГБ | 93.7% | `unsloth/gpt-oss-20b-GGUF` |

---

## 3. Методология

### Бенчмарк SMAB

[SMAB](https://github.com/CacinieP/SMAB) — «Small Model Agent Bench», заточен под итерацию по небольшим
моделям: короткие редактируемые кейсы, детерминированное исполнение, атрибуция по измерениям.
BFCL не заменяет — дизайн заимствует у него разбиение simple/multiple/parallel/relevance/multi-turn.

- **28 двуязычных эпизодов** (core/OOD, горизонты вызовов 0/1/2/3+, похожие инструменты-дистракторы,
  параллельные вызовы, отсутствующие аргументы, транзиентные и терминальные ошибки). Все инструменты
  на локальных фикстурах — **реальных побочных эффектов нет**.
- **7 измерений:** relevance (нужно ли вообще вызывать), selection (какой из похожих инструментов),
  arguments (извлечение и нормализация), planning (порядок и зависимости), state_tracking
  (использованы ли результаты вызова), recovery (таймаут/пусто/распродано), stopping (остановиться вовремя).
- **Две метрики:** `overall` — частичный балл по измерениям; `perfect-case rate` — доля кейсов, где все
  измерения максимальны. Есть режим повторов с `pass^k` (оценка τ-bench), в этой кампании не использовался.

### Протокол прогона

Строго по README, одинаково для всех моделей и движков:

```bash
PYTHONPATH=src python3 -m smab run \
  --model <id> --base-url <endpoint>/v1 \
  --tool-format native --schema-variant original \
  --temperature 0 --max-tokens 512 --seed 0 --timeout 1800 \
  [--extra-body '{"chat_template_kwargs":{"enable_thinking":false}}']
```

Перед каждым прогоном — `smab probe` (12 проверок: native tools, все уровни `tool_choice`, многоходовой
round-trip, параллельные вызовы, `json_object`, диалекты структурного вывода) и проверка, что заявленный
`id` модели действительно отвечает.

### Замер скорости

Скрипт `measure_decode_long.py`: два промпта (длинный текст и код), **префилл** = TTFT и токены/с,
**декод** = 256 токенов после прогрева. Ручной замер даёт «эффективную» скорость; для спекулятивных
конфигураций t/s считает *принятые* токены, поэтому КПД шины по нему вычислять нельзя (веса читаются
один раз на проход верификации, а не на токен).

### Три правила сопоставимости (выведены по ходу кампании)

1. **Никогда не сравнивать стенное время из разных моментов.** Одна и та же команда давала 51 → 25 →
   19.5 → 15.5 t/s. Безвентиляторный Air греется: 10 минут 15B-MoE на полной шине роняют декод втрое,
   а `pmset -g therm` при этом пишет «no thermal warning recorded».
2. **Сравнение только back-to-back**, попеременно, по 6–12 замеров на конфигурацию, в одном состоянии.
3. **Расхождение stdout и JSON — признак порчи прогона.** Поймано, когда два скрипта одновременно
   боролись за один сервер: каждый шаг делает `pkill llama-server`, то есть один убивал сервер под
   кейсами другого (получилось 96.6% вместо 97.6%). Перед серией — `pgrep -fl "smab run"`.

---

## 4. Результаты

### 4.1 Качество: все полные прогоны (28 кейсов, temp=0, seed=0)

Данные выгружены из `runs/*.json` — не из памяти.

| Overall | Модель / конфигурация | Движок | ток/кейс | мин | args | plan | recov | relev | sel | state | stop |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| **99.2%** | E2B QAT + MTP, **бюджет мышления 256** | llama.cpp b13004 | 470 | 10.0 | 100 | 100 | 98 | 100 | 100 | 94 | 100 |
| 98.8% | E2B QAT, мышление ON (без ограничения) | llama.cpp 9690 | 497 | 13.2 | 100 | 100 | 98 | 98 | 100 | 94 | 100 |
| 98.8% | E2B QAT + MTP, бюджет 1024 | llama.cpp b13004 | 496 | 9.2 | 100 | 100 | 98 | 98 | 100 | 94 | 100 |
| 98.8% | E2B QAT, мышление ON (эталонный) | llama.cpp 9690 | 497 | 8.1 | 100 | 100 | 98 | 98 | 100 | 94 | 100 |
| 98.5% | Gemma 4 E4B | llama.cpp | 364 | 13.1 | 100 | 95 | 98 | 100 | 100 | 94 | 100 |
| 97.8% | Granite 4.2-8B Q4_K_M | llama.cpp | 132 | 20.5 | 94 | 100 | 90 | 100 | 100 | 100 | 100 |
| **97.6%** | **E2B QAT + MTP `n_max=2` (боевой режим)** | llama.cpp 9690 | 87 | **0.9** | 97 | 100 | 92 | 100 | 98 | 100 | 96 |
| 97.6% | E2B QAT + MTP `n_max=3` | llama.cpp 9690 | 87 | 1.0 | 97 | 100 | 92 | 100 | 98 | 100 | 96 |
| 97.6% | E2B QAT, мышление OFF | llama.cpp 9690 | 87 | 3.6 | 97 | 100 | 92 | 100 | 98 | 100 | 96 |
| 97.6% | E2B QAT, мышление OFF (back-to-back) | llama.cpp 9690 | 87 | 2.1 | 97 | 100 | 92 | 100 | 98 | 100 | 96 |
| 97.6% | E2B QAT, `--reasoning off` (контроль b13004) | llama.cpp b13004 | 87 | 1.5 | 97 | 100 | 92 | 100 | 98 | 100 | 96 |
| 97.6% | Gemma 4 26B-A4B | llama.cpp | 343 | 15.1 | 100 | 100 | 98 | 91 | 100 | 100 | 100 |
| 97.2% | Gemma 4 12B MTP | AX Engine | 91 | 23.9 | 100 | 100 | 100 | 87 | 100 | 100 | 100 |
| 97.0% | MiniCPM5-15B-A2.5B, мышление ON | llama.cpp b13004 | 236 | 10.6 | 100 | 96 | 100 | 93 | 94 | 100 | 100 |
| 96.9% | MiniCPM5-15B-A2.5B, мышление OFF | llama.cpp b13004 | 86 | 5.5 | 100 | 98 | 100 | 87 | 100 | 100 | 100 |
| 96.6% | E2B QAT | **mistral.rs** 0.9.5 | 88 | 1.3 | 97 | 100 | 79 | 100 | 100 | 100 | 100 |
| ~~96.6%~~ | ~~E2B, `--reasoning off`~~ — **НЕВАЛИДЕН**: сервер убивался параллельным скриптом | llama.cpp b13004 | 86 | 2.1 | 97 | 100 | 92 | 100 | 98 | 100 | 88 |
| 96.2% | LFM2.5-24B-A2B | MLX | 327 | 10.9 | 100 | 100 | 92 | 100 | 89 | 94 | 95 |
| 95.8% | Granite 4.2-3B Q4 | llama.cpp | 139 | 9.3 | 93 | 100 | 78 | 100 | 100 | 100 | 100 |
| 95.1% | MiniCPM5-2B 8-bit | mlx_lm | 83 | 6.9 | 90 | 100 | 87 | 100 | 89 | 100 | 100 |
| 94.9% | Gemma 4 12B 4bit | omlx | 92 | 26.0 | 100 | 100 | 95 | 80 | 100 | 100 | 100 |
| 94.8% | Gemma 4 12B | Ollama (MLX) | 247 | 33.7 | 100 | 100 | 100 | 76 | 100 | 100 | 100 |
| 94.7% | LFM2.5 | llama.cpp | 327 | 12.5 | 100 | 97 | 90 | 100 | 90 | 100 | 86 |
| 94.6% | MiniCPM5-2B 8-bit (back-to-back) | **SGLang** MLX | 80 | 2.2 | 90 | 100 | 91 | 100 | 89 | 100 | 92 |
| 94.6% | MiniCPM5-2B 8-bit | SGLang MLX | 81 | 1.7 | 90 | 100 | 91 | 100 | 89 | 100 | 92 |
| 94.6% | MiniCPM5 Q8 + DSpark | llama.cpp b13004 | 80 | 3.9 | 90 | 100 | 91 | 100 | 89 | 100 | 92 |
| 93.7% | gpt-oss-20B Q8_0 | llama.cpp | 142 | 9.9 | 100 | 94 | 93 | 80 | 100 | 100 | 100 |
| 93.1% | E2B **не-QAT** UD-Q4_K_XL | llama.cpp 9690 | 83 | 2.0 | 97 | 100 | 79 | 88 | 98 | 100 | 96 |
| 93.1% | E2B не-QAT + MTP | llama.cpp 9690 | 83 | 1.2 | 97 | 100 | 79 | 88 | 98 | 100 | 96 |
| 89.4% | Granite H-Tiny | MLX (с фиксом) | 114 | 4.6 | 100 | 88 | 95 | 67 | 92 | 100 | 100 |
| 87.4% | MiniCPM5 Q4 + DSpark | llama.cpp b13004 | 101 | 4.5 | 74 | 98 | 91 | 94 | 70 | 100 | 88 |
| 87.1% | Granite H-Tiny Q4 | llama.cpp | 107 | 5.6 | 97 | 88 | 82 | 62 | 100 | 100 | 100 |
| 60.8% | Gemma 4 12B MTP | AX Engine (старый) | 130 | 25.4 | 71 | 41 | 59 | 69 | 31 | 67 | 86 |
| 53.5% | Granite H-Tiny | MLX (без фикса) | 176 | 6.7 | 45 | 62 | 65 | 58 | 46 | 42 | 49 |
| 44.5% | MiniCPM5-2B Q8 (json prompt) | llama.cpp 9690 | 41 | 0.8 | 31 | 56 | 38 | 62 | 38 | 56 | 29 |
| 39.3% | MiniCPM5-2B Q8 | **mistral.rs** 0.9.5 | 33 | 0.9 | 42 | 21 | 19 | 75 | 33 | 33 | 31 |
| 39.3% | MiniCPM5-2B Q8 | llama.cpp 9690 | 32 | 0.7 | 42 | 21 | 19 | 75 | 33 | 33 | 31 |

### 4.2 Скорость (префилл / декод)

| Конфигурация | Префилл | Декод | Условия |
|---|---:|---:|---|
| **E2B QAT + MTP `n_max=2`** (боевой) | 143–156 t/s | **61.24 t/s** (58.4–64.1, n=8) | прохладная машина, A/B попеременно |
| E2B QAT + MTP `n_max=3` | 143–156 | 56.71 (52.0–62.7, n=8) | там же |
| E2B QAT, без спекуляции | 143–156 | **48.73** (42.5–53.9, n=12) | там же |
| E2B QAT, без спекуляции | — | 15–25 | прогретая машина (термальный дрейф) |
| E2B **не-QAT**, без спекуляции | — | 19.8–20.3 | прогретая машина |
| E2B на **mistral.rs** | — | 40.0–40.8 | 2026-12-05 |
| MiniCPM5-2B на **SGLang/MLX** | 111.0 / 168.5 | **31.14 / 31.48** | 2026-12-05 |
| MiniCPM5-2B на **mlx_lm.server** | — | 7.04 | те же веса |
| MiniCPM5-2B на **mistral.rs** | 38.5 / 275.8 | 23.98 / 23.87 | вызовы не парсятся |
| MiniCPM5-15B-A2.5B (MoE) | 48.7 / 49.3 | **10.60 / 10.67** | Q4_K_M 9.12 ГБ |
| MiniCPM5-15B-A2.5B с `-cmoe` (эксперты в CPU) | — | 9.25–10.09 | стало хуже |
| Gemma 4 E2B на **Ollama MLX+MTP** | 88–96 | 17.1–23.1 | nvfp4, 7.5 ГБ |

**КПД шины** (только там, где расчёт осмыслен — dense-модели; ~102 ГБ/с):

| Конфигурация | t/s × байты/токен | КПД |
|---|---|---:|
| Калибровка: LLaMA-7B Q4_0 (community, llama.cpp) | 21.9 × 3.9 ≈ 85 ГБ/с | **86%** ← практический потолок llama.cpp на dense |
| MiniCPM5-2B dense (2.67 ГБ) в SGLang | 31.1 × 2.67 ≈ 83 ГБ/с | **81%** |
| MiniCPM5-2B dense (2.67 ГБ) в llama.cpp, утром | 30.4–33.2 × 2.67 ≈ 81–89 ГБ/с | **77%** |
| MiniCPM5-2B bf16 (5.03 ГБ) в mlx_lm | 6.87 × 5.03 ≈ 35 ГБ/с | 34% |
| MiniCPM5-2B 8-bit (2.67 ГБ) в mlx_lm | 7.04 × 2.67 ≈ 19 ГБ/с | **18%** ← не bandwidth-bound, рантайм тормозит |
| MiniCPM5-15B-A2.5B MoE (≈2.3 ГБ активных) | 10.6 × 2.3 ≈ 24 ГБ/с | **24%** ← узкое место: gather экспертов |

**Для Gemma 4 E2B этот расчёт неприменим:** модель разреженная (PLE — per-layer embeddings, ~2B
активных при 5B полных), поэтому «t/s × размер файла» даёт физически невозможные 128 ГБ/с. Долю шины у
E2B без замера активных байт на токен корректно не посчитать — и это отдельный открытый вопрос.

Для MoE узкое место — не шина и не флаги, а **сбор экспертов** (gather по 160 экспертам на Metal).

### 4.3 Мышление: цена и качество

| Режим E2B QAT | Overall | perfect | ток/кейс | Время |
|---|---:|---:|---:|---:|
| off | 97.6% | 85.7% | 87 | **56–92 с** |
| **бюджет 256** | **99.2%** | **92.9%** | 470 | 599 с |
| бюджет 1024 | 98.8% | 89.3% | 496 | 554 с |
| без ограничения | 98.8% | 89.3% | 497 | 486–792 с |

Модель почти никогда не нуждается в >256 токенах размышления; всё сверх — болтовня, которая на
relevance стоит 2 пункта.

---

## 5. Проверка рецептов из интернета и документов

### 5.1 Что сработало

| Рецепт | Источник | Результат на практике |
|---|---|---|
| **MTP-драфт для llama.cpp** | найдено в файлах репозитория квантов; механизм описан в [блоге Ollama](https://ollama.com/blog/faster-gemma-4-mlx-mtp) | `mtp-gemma-4-E2B-it.gguf` (59 МБ) + `--spec-type draft-mtp` → **+16% декода**, качество побитово то же |
| **Глубина драфта 2, не 3** | заметки по Qwen-MTP (vault, `Llama.cpp Tuning.md`) | `n_max=2` **+8%** к `n_max=3`: acceptance по позициям 0.64/0.48/0.37 |
| **Бюджет мышления** | `Gemma 4 Llama-Server Settings Memo 2026-08-29.md` (vault) | `--reasoning-budget 256` → **99.2%**, лучший результат кампании |
| **SGLang — рекомендуемый бэкенд для MiniCPM5** | [карточка модели](https://huggingface.co/openbmb/MiniCPM5-2B) | подтверждено независимо: единственный стек, где XML-вызовы парсятся (94.6% против 39.3%) |
| **prebuilt-бинарник mistral.rs** | [mistralrs.dev/install.sh](https://mistralrs.dev/install.sh) | 0.9.5 без Rust и sudo, за минуту; Gemma 4 работает (96.6%) |
| **SGLang на Apple Silicon через `srt_mps`** | [docs/hardware-platforms/apple_metal.mdx](https://github.com/sgl-project/sglang/blob/main/docs/docs/hardware-platforms/apple_metal.mdx) | работает, но нужен обход: замена `pyproject.toml` и запуск из `/tmp` |
| **4-битный квант достаточно хорош для агентных циклов** | `Gemma_misc_notes.mkd` (vault) | QAT-Q4 даёт 97.6–99.2%, лучший результат кампании |
| **`-np 1` и `--cache-ram 0` обязательны** | vault (`Llama.cpp Tuning.md`), лог llama.cpp | подтверждено: иначе чекпоинты съедают память и уводят в своп |
| **`-ctv` не ставить (q8_0 V медленнее FP16 на M2)** | vault | подтверждено: с `-ctk/-ctv q8_0` декод 15.5 против 19.5 t/s |

### 5.2 Что не сработало

| Рецепт | Источник | Что вышло |
|---|---|---|
| **Ollama 0.31+ MLX+MTP: «до 90% быстрее»** | [блог Ollama](https://ollama.com/blog/faster-gemma-4-mlx-mtp) | На M2 — **ноль**: 17–23 t/s против 48–61 у llama.cpp. Бенчмарк снят на M5 Max с nvfp4 (у M2 нет аппаратного fp4), тег 7.5 ГБ против 2.62 ГБ, префилл 88–96 против 143–156. Плюс через OpenAI-эндпоинт не гасится мышление (`think:false` игнорируется) |
| **«QAT хуже на needle-in-haystack и в коде» → брать не-QAT** | `Gemma_misc_notes.mkd` (vault) | На SMAB **наоборот**: не-QAT **93.1%** против 97.6% у QAT. QAT обучен быть устойчивым к 4 битам, на tool-calling это видно сильнее всего |
| **DSpark для ускорения MiniCPM5** | [карточка модели](https://huggingface.co/openbmb/MiniCPM5-2B) | На Apple не работает **по решению рантайма**: `ValueError: DSpark speculative decoding only supports CUDA, NPU or XPU device`. В llama.cpp b13004 работает, но требует Q8 (94.6%), а с Q4 падает до 87.4% |
| **`--n-cpu-moe` / `-cmoe` для MoE** | vault `Llama.cpp Tuning.md` (там: без `-ngl` 59 t/s против 17.8 с `-ngl 16/26`) | На unified memory **хуже**: 9.25–10.09 против 10.60 t/s. Там узкое место — PCIe, которого на Apple нет; здесь — gather по экспертам |
| **`--threads-batch 8`** | `Gemma 4 Llama-Server Settings Memo` (позиция GPT в панели) | **Вешает 32k-префилл** (>1 ч без ответа) — флаг не использовать |
| **`--spec-type ngram-simple`** | vault `Llama.cpp Tuning.md` | В пределах шума: 19.5–21.2 против 19.4–19.7 t/s; на длинном синтетическом тексте повторяющихся фрагментов мало |
| **`--cache-reuse 256`** | `Gemma_misc_notes.mkd` | llama.cpp сам пишет: `cache reuse is not supported - ignoring` для gemma4 |
| **`sudo sysctl iogpu.wired_limit_mb=20480`** | vault | Неприменимо: sudo на машине нет |

### 5.3 Требует дальнейших экспериментов

| Гипотеза | Почему не закрыта |
|---|---|
| **DSpark-драфт 0.86 ГБ для MiniCPM5-15B** | Не проверен: при принятии 30–50% дал бы 15–20 t/s, но базовые 10.6 t/s всё равно вдвое медленнее E2B |
| **`--spec-type ngram` на самой задаче SMAB** | Эффект на повторяющемся JSON tool-call не измерен — только на синтетических промптах |
| **`--reasoning-preserve` в многошаговых циклах** | Карточка Gemma 4 советует возвращать мышление в историю для сохранения chain-of-thought; в SMAB не моделировалось |
| **Бюджеты между 0 и 256** (64/128) | Возможен ещё более выгодный угол: 99.2% уже при 256, но, возможно, 128 даёт то же качество вдвое быстрее |
| **`-t 4` (только P-ядра)** | Не измерялся; при `-ngl 99` влияние CPU-потоков на префилл не проверено |
| **mistral.rs на другом кванте Gemma 4** | Разрыв с llama.cpp — 1 пункт на одном кванте; других прогонов нет |
| **Q8_0 GGUF при 125 ГБ/с (M5/M4 Pro)** | Весь расчёт потолка сделан для 102 ГБ/с M2; на быстрой шине пропорции могут сместиться в сторону более крупных моделей |

---

## 6. Скрипт запуска оптимальной конфигурации

Боевой режим (максимум скорости при 97.6%): `harness/start_e2b_optimal.sh`

```bash
#!/bin/zsh
# Gemma 4 E2B QAT + MTP-драфт на llama.cpp: 97.6% SMAB, 61 t/s, 56 с на прогон.
# Проверено на MacBook Air M2 24 ГБ. Режим качества: REASONING_BUDGET=256 (99.2%, но ~10 мин).
set -u
PORT=${PORT:-8080}
GGUF=~/Projects/SMAB/models/e2b-text/gemma-4-E2B-it-qat-UD-Q4_K_XL.gguf   # 2.62 ГБ, QAT
DRAFT=~/Projects/SMAB/models/e2b-mtp-draft/mtp-gemma-4-E2B-it.gguf       # 59 МБ, MTP-драфт
LS=${LS:-/opt/homebrew/bin/llama-server}

REASON=""
if [ -n "${REASONING_BUDGET:-}" ]; then
  LS=~/Projects/SMAB/bin/llama-b13004/llama-server   # brew 9690 флага --reasoning не знает
  REASON="--reasoning on --reasoning-budget ${REASONING_BUDGET}"
fi

SPEC=""
if [ "${NOMTP:-0}" != "1" ] && [ -f "$DRAFT" ]; then
  SPEC="-md $DRAFT --spec-type draft-mtp --spec-draft-n-max ${NMAX:-2}"   # n_max=2 быстрее 3 на 8%
fi

pkill -f "[l]lama-server" 2>/dev/null; sleep 3

"$LS" \
  -m "$GGUF" \
  --alias gemma-4-e2b \
  -c 8192 \
  -ngl 99 \
  -fa on \
  --jinja \
  -np 1 \
  --cache-ram 0 \
  ${=SPEC} \
  ${=REASON} \
  --host 127.0.0.1 \
  --port "$PORT"

# Проверка в другом терминале:
#   curl -s http://127.0.0.1:8080/v1/models | python3 -c "import json,sys;print(json.load(sys.stdin)['data'][0]['id'])"
# Мышление для OpenAI-совместимых запросов гасится в теле запроса:
#   "chat_template_kwargs": {"enable_thinking": false}
```

`-c 8192` достаточно для SMAB; для длинного контекста поднимать до 32768 и следить за памятью
(`-c 0` опасен: blow-out до генерации). Обязательный минимум, без которого качество рушится:
`--jinja` (chat template → tool calls), `-np 1`, `--cache-ram 0`.

### Прогон бенчмарка

```bash
cd ~/Projects/SMAB && export PYTHONPATH=src
python3 -m smab probe --model gemma-4-e2b --base-url http://127.0.0.1:8080/v1
python3 -m smab run --model gemma-4-e2b --base-url http://127.0.0.1:8080/v1 \
  --tool-format native --schema-variant original \
  --temperature 0 --max-tokens 512 --seed 0 --timeout 1800 \
  --extra-body '{"chat_template_kwargs":{"enable_thinking":false}}' \
  --output runs/llamacpp-e2b-qat-mtp2-native.json \
  --report runs/llamacpp-e2b-qat-mtp2-native.md
```

**Ожидаемо:** `overall=97.6%`, `perfect_cases=85.7%`, 87 токенов на кейс, 56–92 с (зависит от нагрева).

---

## Дополнение 2026-12-26: gmlx, глубина MTP n_max=4 и E4B без мышления

| Прогон | Движок | Overall | perfect | ток/кейс | Время | Декод |
|---|---|---:|---:|---:|---:|---:|
| **Gemma 4 E4B non-QAT, мышление off, MTP n_max=2** | llama.cpp 9690 | **98.9%** | **92.9%** (26/28) | 71 | 237 с | 19.2 t/s (mg) / 12.7 (SMAB) |
| Gemma 4 E2B QAT, MTP n_max=4 | llama.cpp 9690 | 97.6% | 85.7% | 87 | 63.2 с | 57.8 t/s (SMAB) |
| Gemma 4 E2B QAT | gmlx 0.5.10 `serve` | 97.6% | 85.7% | 87 | 58.9 с | 53.4 t/s (SMAB) |

- **gmlx** (GGUF Q4_K_XL как есть, MLX-кернелы): качество совпало с llama.cpp до десятых на всех категориях — движок на качество SMAB не влияет, скорость чуть ниже (53.4 против ~61 t/s).
- **E2B MTP `n_max=4`**: качество то же (точная спецуляция), но 63.2 с против 55.8 с у `n_max=2`; acceptance по позициям 0.69/0.53/0.43/**0.35** — 4-я позиция драфта принимается слишком редко.
- **E4B non-QAT с мышлением off**: 98.9% (26/28), +1.3 п.п. к E2B и лучше «думающего» E4B (98.5%, 364 ток/кейс, 13.1 мин); провалы только `plan_002` (80%) и `recover_002` (90%).
- **Скорость E4B на M2 (measure_gen 256, ABBA)**: MTP `n_max=3` 23–24 t/s > без MTP 20.5–21.7 > `n_max=2` 16.2–18.0. Для E4B оптимум по скорости — `n_max=3` (в отличие от E2B); детали и сырые логи — [`e4b-mtp-speed-2026-12-26/`](e4b-mtp-speed-2026-12-26/README.md).

## Дополнение 2026-12-29: OCC-4B на Unsloth Studio (`occ-ai/OCC-4B-GGUF`, Q8_0)

Две версии (instruct и thinking) на одном сервере Unsloth Studio `:8888` (llama.cpp, `-c 65536`, KV `q8_0`,
`--spec-type draft-mtp --spec-draft-n-max 3`, `--reasoning on --reasoning-budget 1024`), native/original,
T=0, max_tokens 512, seed 0:

| Режим | Overall | Perfect | ток/кейс | Время | Эфф. t/s | args | plan | recov | relevance | sel | state | stop |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| instruct (мышление off) | 93.5% | 85.7% | 229 | 5.6 мин | 19.2 | 97.8 | 100 | 100 | **66.7** | 97.6 | 93.3 | 92.9 |
| thinking (budget 1024) | **93.8%** | 85.7% | 390 | **23.0 мин** | 7.9 | 98.6 | 100 | 100 | **83.3** | 96.4 | 86.7 | 92.3 |

- Обе версии далеки от Gemma 4 E2B (97.6%) и E4B (98.9%) и тратят в 3–6× больше токенов на кейс.
- Thinking поднимает relevance (+16.6 п.п., цикл `rel_006` исчезает), но просаживает state_tracking/selection и стоит 4× времени и +70% токенов; итог +0.3 п.п.
- Провалы: instruct — `rel_006` 0% (`max_turns`), `rel_005` 55.6%, `arg_003` 77.8%, `recover_002` 83.3%; thinking — `rel_005` 0% (`max_turns`), `sel_004` и `recover_002` по 66.7%.
- Probe: 10 ok / 2 unsupported, рекомендован `native`, constrained decoding — `sglang-json-schema`.
- Прогоны: `runs/unsloth-occ4b-native.{json,md}`, `runs/unsloth-occ4b-thinking-native.{json,md}`, probe — `runs/probe-unsloth-occ4b.{json,md}`.

## Приложение: артефакты

| Что | Где в репозитории |
|---|---|
| 44 прогона SMAB (json + md) | [`runs/`](runs/) |
| Сводка 38 полных прогонов | [`summary.csv`](summary.csv) |
| Лестница результатов | [`STANDINGS.md`](STANDINGS.md) |
| Разборы движков (SGLang, mistral.rs, Olama, AX) | [`../../engines/`](../../engines/) |
| Рецепты (MTP, бюджет мышления, проверка советов) | [`../../recipes/`](../../recipes/) |
| Скрипты запуска и замеров | [`../../harness/`](../../harness/) |
| Статья и внешние memo | [`../../habr-post/`](../../habr-post/), [`../../info/`](../../info/) |

