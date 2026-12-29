# Текущий расклад: модели × движки (SMAB, 28 кейсов)

## Живая конфигурация (2026-12-05)
| Порт | Модель | Движок | Overall | Время | Декод |
|---|---|---|---:|---:|---:|
| :8080 | Gemma 4 E2B UD-Q4_K_XL (2.62 ГБ) | llama.cpp 9690 | **97.6%** | **2.1 мин** | **47–49 t/s** |
| :30000 | MiniCPM5-2B 8-bit (2.67 ГБ) | SGLang MLX | 94.6% | 2.2 мин | 22–30 t/s |

## Честное сравнение back-to-back (один момент времени, одна температура)
| Модель | Overall | perfect | Время | ток/кейс | эфф t/s | args | plan | recov | relev | select | state | stop |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Gemma 4 E2B / llama.cpp | **97.6%** | 85.7% | **2.1 мин** | 87 | 19.6 | 96.4 | 100 | **100** | 100 | **100** | 93.3 | 97.9 |
| MiniCPM5-2B / SGLang | 94.6% | 85.7% | 2.2 мин | 80 | 17.2 | 92.8 | 100 | 93.8 | 100 | 92.9 | 93.3 | 96.4 |

**Главная поправка:** преимущество MiniCPM5 по стенным часам (1.7 против 3.6 мин) было АРТЕФАКТОМ РАЗНОЙ ТЕМПЕРАТУРЫ.
При back-to-back разница исчезла (2.1 против 2.2 мин), а по качеству E2B выигрывает 3.0 пункта.
Вывод: **E2B остаётся оркестратором**, SGLang не меняет выбор модели — он лишь делает MiniCPM5 пригодной.

## Все прогоны на 28 кейсах (поOverall)
| Overall | Модель | Движок | Время | ток/кейс |
|---:|---|---|---:|---:|
| **98.9%** | **Gemma 4 E4B non-QAT (мышление OFF, MTP n_max=2)** | **llama.cpp** | **4.0 мин** | **71** |
| 98.8% | Gemma 4 E2B (мышление ON) | llama.cpp | 8.1–13.2 мин | 497 |
| 98.5% | Gemma 4 E4B (мышление ON) | llama.cpp | 13.1 мин | 364 |
| 97.8% | Granite 4.2-8B Q4_K_M | llama.cpp | 20.5 мин | 132 |
| **97.6%** | **Gemma 4 E2B (мышление OFF)** | **llama.cpp** | **2.1–3.6 мин** | **87** |
| 97.6% | Gemma 4 26B-A4B | llama.cpp | 15.1 мин | 343 |
| 97.2% | Gemma 4 12B MTP | AX Engine | 23.9 мин | 91 |
| 96.2% | LFM2.5-24B-A2B | MLX | 10.9 мин | 327 |
| 95.8% | Granite 4.2-3B Q4 | llama.cpp | 9.3 мин | 139 |
| 95.1% | MiniCPM5-2B 8-bit | mlx_lm | 6.9 мин | 83 |
| 94.9% | Gemma 4 12B 4bit | omlx | 26.0 мин | 92 |
| 94.8% | Gemma 4 12B | Ollama (MLX) | 33.7 мин | 247 |
| 94.7% | LFM2.5 | llama.cpp | 12.5 мин | 327 |
| **94.6%** | **MiniCPM5-2B Q8 + DSpark** | llama.cpp b13004 | 3.9 мин | 80 |
| **94.6%** | **MiniCPM5-2B 8-bit** | **SGLang MLX** | **1.7–2.2 мин** | 80–81 |
| **93.8%** | **OCC-4B Q8_0 (thinking on, budget 1024)** | **Unsloth Studio** | 23.0 мин | 390 |
| 93.7% | gpt-oss-20B Q8_0 | llama.cpp | 9.9 мин | 142 |
| 93.5% | OCC-4B Q8_0 (instruct, мышление off) | Unsloth Studio | 5.6 мин | 229 |
| 89.4% | Granite H-Tiny | MLX | 4.6 мин | 114 |
| 87.4% | MiniCPM5-2B Q4_K_M + DSpark | llama.cpp | 4.5 мин | 101 |
| 87.1% | Granite H-Tiny Q4 | llama.cpp | 5.6 мин | 107 |
| 60.8% | Gemma 4 12B MTP | AX Engine (старый прогон) | 25.4 мин | 130 |
| 53.5% | Granite H-Tiny | MLX (без фикса) | 6.7 мин | 176 |
| 44.5% | MiniCPM5-2B Q8 | llama.cpp 9690 (`--tool-format json`) | 0.8 мин | 41 |
| 39.3% | MiniCPM5-2B Q8 | llama.cpp 9690 (native, парсер не построен) | 0.7 мин | 32 |

## Движки: что с чем работает
| Движок | Работает | Ключевые ограничения |
|---|---|---|
| **llama.cpp** (brew 9690) | Gemma 4, Granite, gpt-oss, LFM2.5 | нет парсера `minicpm` → MiniCPM5 отдаёт вызовы сырым текстом (39–44%) |
| **llama.cpp b13004** | всё выше + MiniCPM5 + DSpark | декод на 25–30% медленнее 9690; ngram-спекдекод бесполезен |
| **SGLang MLX** | MiniCPM5, простые dense-архитектуры | Gemma 4 E2B НЕЛЬЗЯ: `auxiliary cache state + sliding-window` NotImplementedError; нужен `--tool-call-parser minicpm5`; клон в корне проекта затеняет пакет |
| **mlx_lm.server** | MiniCPM5, LFM2.5, Granite | в 4.4 раза медленнее SGLang на тех же весах |
| **Ollama** | MiniCPM5 | тег `:local` ломает запросы (404) и удаление |
| **AX Engine / omlx** | Gemma 4 12B | 2.4–3.4 эфф t/s, непригодно для оркестратора |
