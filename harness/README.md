# harness — скрипты прогонов и замеров

Всё, чем запускались серверы и снимались цифры. Скрипты писались под конкретные прогоны, поэтому
в них зашиты имена моделей и порты; для нового эксперимента проще взять подходящий как шаблон.

## Запуск серверов

| Скрипт | Что запускает |
|---|---|
| `start_e2b_optimal.sh` | **победитель кампании**: Gemma 4 E2B QAT + MTP-драфт `n_max=2`. Режим качества — `REASONING_BUDGET=256` (переключает бинарник на b13004 и включает `--reasoning-budget`) |
| `run_llamacpp_26b.sh` | Gemma 4 26B A4B через llama.cpp + MTP |
| `run_omlx.sh`, `run_ax.sh` | oMLX и AX Engine |
| `smab_backends.zsh` | прогон SMAB по нескольким бэкендам подряд |
| `run_<model>.sh` | по одному скрипту на модель: `run_e2b.sh`, `run_e4b.sh`, `run_gptoss.sh`, `run_granite*.sh`, `run_lfm25*.sh`, `run_minicpm*.sh`, `run_htiny_gguf.sh` |
| `Modelfile.minicpm5` | Modelfile для Ollama |

## Замеры скорости

| Скрипт | Метрика |
|---|---|
| `measure_decode_long.py` | префилл (по TTFT) и декод на двух промптах — длинный текст и код; основной инструмент кампании |
| `measure_gen.py` | 256 фиксированных токенов со стримингом, TTFT отдельно от декода |
| `measure_mlx.py` | то же для MLX-рантаймов |
| `backtoback.sh` | попеременный A/B двух конфигураций (единственный корректный способ сравнивать на греющемся Air) |
| `ab_nmax.sh`, `sweep_dspark_depth.sh`, `sweep_minicpm_newcpp.sh` | свипы глубины драфта и версий сборки |
| `budget.py` | разбор бюджета байтов GGUF |

## Тесты гипотез о флагах

`test_cpumoe.sh` (эксперты на CPU), `test_e2b_kv.sh`, `test_kv_f16.sh`, `test_26b_kv.sh` (квантование KV),
`test_clean.sh`, `test_lfm25_fa.sh`, `test_lfm25_min.sh`, `probe_lfm25_gpu.sh`, `control_e2b.sh`,
`control_e2b_smab.sh`, `control_minicpm_old.sh` (контрольные перезамеры), `tune_26b.sh`, `test_gmlx.sh`.

## Утилиты и харнесс

| Файл | Назначение |
|---|---|
| `test_gemma_m2.zsh` | single-shot харнесс: отзывчивость, поиск, инструменты, код; `MOCK=1` — самопроверка |
| `summarize.py` | сводка по `runs/*.json` |
| `gguf_info.py` | разбор заголовка GGUF (arch, число экспертов, контекст) |
| `gguf_template.py`, `adapters.py.fixed` | правки chat-template и адаптеров под tool-calling |
| `README-gemma4-m2-backends.md` | прежний общий README кампании (перенесён из отдельного репозитория) |
| `results-2026-08/` | выводы харнесса за август 2026 (сырые каталоги прогонов) |

## Правила, без которых цифры не сравнить

1. Мерить только на простое: посторонняя нагрузка роняет декод вдвое.
2. Сравнивать конфигурации попеременно (`backtoback.sh`), а не последовательно — Air греется,
   один и тот же сервер давал 51 → 25 → 19.5 → 15.5 t/s.
3. Перед серией проверять, что никто не гоняет свой прогон: `pgrep -fl "smab run"`. Два скрипта,
   каждый из которых делает `pkill llama-server`, убивают замеры друг друга — так получился
   невалидный прогон 96.6% вместо 97.6%.
