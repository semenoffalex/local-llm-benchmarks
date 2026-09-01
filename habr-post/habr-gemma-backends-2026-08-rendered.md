


*Практический отчёт: llama.cpp, Ollama+MLX, mlx-lm и AX Engine на Gemma 4 12B — в связке «модель-помощник + оркестратор», без агентских многоходовок. Весь текст и код графиков — в одном файле; рендерится через `rmarkdown::render()`.*

## Вводные

Я собираю локального ассистента на MacBook Air M2 (24 ГБ, без вентилятора): **Gemma 4 12B** — модель-помощник, **Maxima** — оркестратор, который вызывает её через OpenAI-совместимый API. Ключевое отличие от типичных бенчмарков: **мне не нужны агентские воркфлоу** — длинные многоходовые сессии на 32K+ токенов, автономные циклы и т.п. Мне нужен помощник, который:

- **быстро отвечает** на 4K–16K контекста (история диалога + системный промпт),
- **лаконичен** — не рассуждает по 1300 токенов на «какая столица Франции»,
- **умеет вызывать инструменты** (tool-calling) — для оркестратора это обязательный минимум,
- **стабильно держит OpenAI-совместимый API** — чтобы оркестратор подключался без костылей.

С этой рамкой я прогнал пять бэкендов детерминированным харнесом: llama.cpp, Ollama 0.32 + MLX (MTP), голый `mlx_lm.server`, AX Engine (macOS 26 Tahoe) и oMLX (соло-сервер с двухъярусным KV-кэшем RAM+SSD).

## Методология

Харнес `test_gemma_m2.zsh` гоняет три навыка через `/v1/chat/completions`:

| Навык | Задача | Ground truth |
|---|---|---|
| Поиск | Извлечь число 10772 из «выдачи» с числами-приманками | Точное совпадение |
| Инструменты | Вызвать `get_weather(city=Tokyo, unit=celsius)` | Имя + аргументы |
| Код | Написать `caesar_shift` и **запустить** против 4 кейсов | Выполнение кода |

Контексты 4K / 8K / 16K / 32K, `temperature=0`, фиксированный seed. Из llama.cpp читаются `timings` — генерация отдельно от префилла (у бэкендов без timings t/s помечен как «включая префилл»).

**Три грабли методологии:**
1. Средний t/s ≠ скорость генерации: без `timings` вы меряете префилл+генерацию вместе. Проверка `prefill + gen ≈ total` обязательна.
2. Thinking-токены Gemma шумят в разы даже при `temp=0` (в моих прогонах — от 1544 до 3515 токенов на одну и ту же задачу). Одиночные замеры wall-time — лотерея.
3. Промпт-кэш llama.cpp держит ~10 ГБ чекпоинтов на длинных промптах — лечится `--cache-ram 0`.

## Данные


``` r
suppressPackageStartupMessages({ library(ggplot2); library(dplyr); library(tidyr) })
source("theme_wong.R")

backend_colors <- c(
  "llama.cpp"  = "#c0392b", "mlx-lm" = "#8e44ad",
  "Ollama+MLX" = "#27ae60", "AX Engine" = "#2980b9",
  "omlx"       = "#e67e22"
)
ctx_levels <- c("4K", "8K", "16K", "32K")

# Данные: единый CSV (data/benchmarks.csv) — замеры кампании 2026-08
bench <- read.csv(file.path("data", "benchmarks.csv"), stringsAsFactors = FALSE)

walltime <- bench |>
  filter(metric == "walltime_search_sec") |>
  rename(seconds = value) |>
  mutate(ctx = factor(ctx, levels = ctx_levels),
         backend = factor(backend, levels = names(backend_colors)))

prefill <- bench |>
  filter(metric == "prefill_tps") |>
  rename(tps = value) |>
  mutate(ctx = factor(ctx, levels = ctx_levels),
         backend = factor(backend, levels = names(backend_colors)))

gen <- bench |>
  filter(metric == "gen_tps") |>
  rename(tps = value) |>
  mutate(backend = factor(backend, levels = names(backend_colors)))

code <- bench |>
  filter(metric == "code_sec") |>
  rename(seconds = value) |>
  mutate(ctx = factor(ctx, levels = c("4K", "8K")),
         backend = factor(backend, levels = names(backend_colors)))

thinking <- bench |>
  filter(metric == "thinking_tokens") |>
  rename(tokens = value) |>
  mutate(backend = factor(backend, levels = names(backend_colors)))

reuse <- bench |>
  filter(metric == "prefix_reuse_ratio") |>
  mutate(backend = factor(backend, levels = names(backend_colors)))
```

## Результаты: что важно для помощника

Время полного ответа (search / tools, минуты) — для ассистента ключевые столбцы 4K–16K:

| Контекст | llama.cpp | mlx-lm | Ollama+MLX | AX Engine | oMLX |
|---|---|---|---|---|---|
| 4K | 1.1 / 1.1 | — | — | **0.95 / 0.9** | — |
| 8K | 2.1 / 1.9 | 7.4 / 5.1 | — | 2.5 / 3.0 | — |
| 16K | 11.8 / 12.7 | 11.2 / 9.4 | 6.1 / 4.6 | **4.5 / 5.0** | 17.2 / 9.1 |
| 32K | 40.2 / 38.7 | 21.0 / 19.1 | **11.0 / 7.5** | — (лимит 16K) | — |


``` r
walltime |>
  ggplot(aes(x = ctx, y = seconds, color = backend, group = backend)) +
  geom_line(linewidth = 1.1, na.rm = TRUE) +
  geom_point(size = 2.5, na.rm = TRUE) +
  scale_y_log10() +
  scale_color_manual(values = backend_colors) +
  labs(title = "Wall-time по бэкендам", subtitle = "Время полного ответа (search), сек — лог-шкала",
       x = "Контекст (filler + задача), токенов", y = "Время ответа, сек (log)",
       color = "Бэкенд") +
  theme_wong(style = "regal", base_size = 13) +
  theme(legend.position = "bottom")
```

![Wall-time по бэкендам: чем больше контекст, тем сильнее разрыв](rmd-figures/walltime-1.png)

**Главный сюрприз:** «MLX» сам по себе не быстрее llama.cpp. Разложим на составляющие.

## Префилл — метрика №1 для агентов

| Бэкенд | Prefill t/s (16–32K) |
|---|---|
| llama.cpp | 12–21 |
| mlx-lm | ~25 |
| Ollama+MLX | 100+ |
| AX Engine | ~40–65 |


``` r
prefill |>
  ggplot(aes(x = ctx, y = tps, color = backend, group = backend)) +
  geom_line(linewidth = 1.1, na.rm = TRUE) +
  geom_point(size = 2.5, na.rm = TRUE) +
  annotate("text", x = "16K", y = 165, size = 3.4, color = "#444",
           label = "оценка: у Ollama+MLX реально выше") +
  scale_color_manual(values = backend_colors) +
  labs(title = "Префилл", subtitle = "Скорость ингеста промпта, ток/с",
       x = "Контекст, токенов", y = "Скорость префилла, ток/с", color = "Бэкенд") +
  theme_wong(style = "regal", base_size = 13) +
  theme(legend.position = "bottom")
```

![Префилл — то, что решает отзывчивость ассистента](rmd-figures/prefill-1.png)

Именно префилл решает всё на контекстах ≥16K: у llama.cpp ингест 27K токенов занимает ~38 минут, у Ollama — единицы. Для агентских сессий (длинная история, многочисленные системные промпты) это критично.

## Генерация: где MTP раскрывается


``` r
gen |>
  ggplot(aes(x = backend, y = tps, fill = backend)) +
  geom_col(alpha = 0.85, width = 0.62) +
  geom_errorbar(aes(ymin = lo, ymax = hi), width = 0.18, linewidth = 0.6) +
  geom_text(aes(label = sprintf("%.1f", tps)), vjust = -1.1, size = 3.8) +
  annotate("text", x = 1.5, y = 8.6, size = 3.2, color = "#555",
           label = "AX Engine: н/д — отвечает 35 токенами (лаконичный режим)") +
  scale_fill_manual(values = backend_colors) +
  coord_cartesian(ylim = c(0, 9.2)) +
  labs(title = "Генерация", subtitle = "Чистая генерация, ток/с; голый mlx-lm без MTP — медленнее всех",
       x = NULL, y = "Чистая генерация, ток/с") +
  theme_wong(style = "regal", base_size = 13) +
  theme(legend.position = "none")
```

![Генерация: MTP даёт ~×1.4–2 к llama.cpp](rmd-figures/gen-1.png)

**Вывод, который стоит запомнить:** весь выигрыш Ollama — это не «MLX быстрее», а **MTP (спекулятивное декодирование) + новые batch-кернелы** из блога Ollama 0.31. Голый `mlx_lm.server` без MTP по декодированию *медленнее* llama.cpp. Я проверил это отдельным прогоном — цифры сходятся.

## Code-тест: MTP на повторяемом коде


``` r
code |>
  ggplot(aes(x = ctx, y = seconds, fill = backend)) +
  geom_col(position = position_dodge(width = 0.7), width = 0.6, alpha = 0.85) +
  geom_text(aes(label = paste0(seconds, "s")),
            position = position_dodge(width = 0.7), vjust = -0.5, size = 3.6) +
  scale_fill_manual(values = backend_colors) +
  coord_cartesian(ylim = c(0, 1700)) +
  labs(title = "Code-тест", subtitle = "Шум thinking-токенов: разброс длины рассуждений у одной модели — до ×2.3",
       x = "Контекст", y = "Время code-теста, сек", fill = "Бэкенд") +
  theme_wong(style = "regal", base_size = 13) +
  theme(legend.position = "bottom")
```

![Code-тест: MTP выигрывает на 8K, проигрывает на 4K](rmd-figures/code-1.png)

| Контекст | llama.cpp | Ollama+MLX (MTP) |
|---|---|---|
| 4K | **453s** | 666s |
| 8K | 1539s | **642s** |

## Неожиданный козырь: лаконичность

Для помощника важнее скорости генерации то, **сколько модель вообще генерирует**. Один и тот же поисковый запрос @16K:


``` r
thinking |>
  ggplot(aes(x = backend, y = tokens, fill = backend)) +
  geom_col(alpha = 0.85, width = 0.62) +
  geom_text(aes(label = tokens), vjust = -0.5, size = 3.8) +
  scale_fill_manual(values = backend_colors) +
  coord_cartesian(ylim = c(0, 1500)) +
  labs(title = "Thinking-токены", subtitle = "Completion-токенов на один поисковый ответ @16K",
       x = NULL, y = "Completion-токены на ответ") +
  theme_wong(style = "regal", base_size = 13) +
  theme(legend.position = "none")
```

![Thinking-токены: AX отвечает в 38 раз короче Ollama](rmd-figures/thinking-1.png)

| Бэкенд | Completion-токенов на ответ |
|---|---|
| **AX Engine** | **35** |
| llama.cpp | 164 |
| mlx-lm | 304 |
| Ollama+MLX | **1337** |

AX-пак отвечает в **38 раз короче** Ollama. Для интерактивного помощника это разница между «ответил мгновенно» и «минуту думал вслух». Обратная сторона: Ollama-шаблон провоцирует длинные рассуждения — полезно для сложных задач, но убийственно для рутины.

## Сессии: prefix reuse — кто переиспользует префикс

Для оркестратора с длинными диалогами (константный system-промпт, растущая история) критично, переиспользует ли сервер KV-кэш префикса между запросами. Тест: turn1 — полный префилл 8k-промпта, turn2 — тот же префикс + хвост диалога.


``` r
reuse |>
  ggplot(aes(x = backend, y = value, fill = backend)) +
  geom_col(alpha = 0.85, width = 0.55) +
  geom_text(aes(label = sprintf("%.1fx", value)), vjust = -0.5, size = 4) +
  scale_fill_manual(values = backend_colors) +
  coord_cartesian(ylim = c(0, 15)) +
  labs(title = "Prefix reuse", subtitle = "Ускорение тёплого запроса (тот же 8k-префикс + хвост), ×",
       x = NULL, y = "Ускорение тёплого запроса, ×") +
  theme_wong(style = "regal", base_size = 13) +
  theme(legend.position = "none")
```

![Prefix reuse: oMLX — единственный с реальным реюзом](rmd-figures/reuse-1.png)

| Бэкенд | turn1 | turn2 | ratio |
|---|---|---|---|
| **oMLX** | 521.9s | 39.4s | **×13.2** |
| AX Engine | 247s (278s с cache_prompt) | 309s (298s) | 0.8–0.9x |

**Вывод:** oMLX — единственный бэкенд с реальным кросс-запросным реюзом (двухъярусный KV-кэш RAM+SSD, заявка подтверждена). AX Engine заявляет `prefix_reuse: true`, но на практике реюз не работает ни по умолчанию, ни с `cache_prompt: true` — capability оказалась маркетингом. Ниша oMLX — «сессионный бэкенд» для оркестратора: медленный холодный старт (~13–15 t/s префилл, без MTP), но тёплые сессии на порядок быстрее всех.

## Tool-calling: все четверо справились

Отдельно проверял обязательный для оркестратора навык: все бэкенды корректно вернули `tool_calls` с `get_weather(city=Tokyo, unit=celsius)` на всех контекстах до 16K (llama.cpp — с `--jinja`, остальные из коробки). Никаких сюрпризов.

## AX Engine: баги, но результат

После апгрейда macOS до Tahoe добрался и до него. Молодой проект (25★, один вендор) — и это чувствуется: пакеты Gemma 4 IT **битые** (загрузчик пропускает vision-шарды; лечится докачкой вручную + запуском по локальному пути, issue заведён). Контекст зашит в 16 384 токена — для помощника это ок, для агентов нет.

Но там, где он работает, он быстрее всех: лучший wall-time на 4K–16K и та самая лаконичность.

## Вердикт под «помощник + оркестратор»

| Бэкенд | Вердикт для моей связки |
|---|---|
| **AX Engine** 🥇 | Лучший выбор при контексте ≤16K: быстрее всех, лаконичнее всех, tool-calling есть. Минусы: баги паков, 25★, контекст-потолок |
| **Ollama + `gemma4:12b-mlx`** 🥈 | Универсал: стабилен, MTP, тянет и 32K если понадобится. Минус: «передумывает» — медленные рутинные ответы |
| llama.cpp 🥉 | Fallback: гибкий конфиг, предсказуемый, но латентность выше всех на 16K |
| mlx-lm | Не для продакшена: gen ~2.3 t/s, без кэш-реюза — только лаборатория |
| **oMLX** | Сессионный бэкенд: единственный с prefix reuse (×13); холодный старт медленный |

**Практический план:** рабочая связка — AX Engine на `:31418`, при контексте >16K (если вдруг понадобится) — переключатель на Ollama. Оба отдают OpenAI-совместимый API, оркестратору разница не видна.

**Три урока:**
1. **Для ассистента решает не gen t/s, а «токены на ответ».** 1337 токенов рассуждений на простой вопрос — главный убийца отзывчивости, и его не видно ни в одном бенчмарке скорости.
2. **Маркетинг меряет на другом железе и под другие сценарии.** Заявки MTP «+90% на кодинге» — про агентов и Aider; для рутины помощника выигрыш скромнее, но лаконичность AX даёт больше, чем любой MTP.
3. **Мерьте на своей рамке.** Один и тот же набор цифр даёт разные вердикты под агентские воркфлоу и под личного помощника — у меня они противоположные (для агентов — Ollama, для помощника — AX).

*Оговорка: все цифры — на конкретном экземпляре (M2 Air 24 ГБ, fanless), кванты между бэкендами не идентичны (QAT Q4_0 vs nvfp4 vs OptiQ-4bit). Практическое сравнение, не лабораторное.*


```
## R version 4.5.2 (2025-10-31)
## Platform: aarch64-unknown-linux-gnu
## Running under: Ubuntu 26.04 LTS
## 
## Matrix products: default
## BLAS:   /usr/lib/aarch64-linux-gnu/blas/libblas.so.3.12.1 
## LAPACK: /usr/lib/aarch64-linux-gnu/lapack/liblapack.so.3.12.1;  LAPACK version 3.12.0
## 
## locale:
##  [1] LC_CTYPE=C.UTF-8       LC_NUMERIC=C           LC_TIME=C.UTF-8       
##  [4] LC_COLLATE=C.UTF-8     LC_MONETARY=C.UTF-8    LC_MESSAGES=C.UTF-8   
##  [7] LC_PAPER=C.UTF-8       LC_NAME=C              LC_ADDRESS=C          
## [10] LC_TELEPHONE=C         LC_MEASUREMENT=C.UTF-8 LC_IDENTIFICATION=C   
## 
## time zone: Europe/Moscow
## tzcode source: system (glibc)
## 
## attached base packages:
## [1] stats     graphics  grDevices utils     datasets  methods   base     
## 
## other attached packages:
## [1] tidyr_1.3.2   dplyr_1.2.1   ggplot2_4.0.3
## 
## loaded via a namespace (and not attached):
##  [1] labeling_0.4.3     RColorBrewer_1.1-3 R6_2.6.1           tidyselect_1.2.1  
##  [5] xfun_0.60          farver_2.1.2       magrittr_2.0.5     gtable_0.3.6      
##  [9] glue_1.8.1         tibble_3.3.1       knitr_1.51         pkgconfig_2.0.3   
## [13] generics_0.1.4     lifecycle_1.0.5    cli_3.6.6          S7_0.2.2          
## [17] scales_1.4.0       grid_4.5.2         vctrs_0.7.3        withr_3.0.3       
## [21] compiler_4.5.2     purrr_1.2.2        tools_4.5.2        pillar_1.11.1     
## [25] evaluate_1.0.5     rlang_1.3.0
```
