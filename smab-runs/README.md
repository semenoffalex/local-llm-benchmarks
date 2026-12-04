# SMAB: один рантайм vs другой (Gemma 4 12B, MacBook Air M2 24 ГБ)

[Small Model Agent Bench](https://github.com/CacinieP/SMAB) v0.2.0, датасет `datasets/core.jsonl`
(28 эпизодов: core 17 / ood 11). Настройки: канал `native`, схема `original`, temperature 0,
`max_tokens` 512, seed 0, `enable_thinking: false`. Один прогон на бэкенд.

Дополняет single-shot харнес (`test_gemma_m2.zsh`): тот мерил отзывчивость и три навыка,
SMAB мерит **агентское качество** по 7 измерениям (relevance / selection / arguments /
planning / state_tracking / recovery / stopping) и чистое время генерации.

## Результаты

| Бэкенд | Модель | Overall | Полностью верные | Статус |
|---|---|---:|---:|---|
| Ollama + MLX (MTP) | `gemma4:12b-mlx` | **94.8%** | 25/28 | стабильно |
| AX Engine (OptiQ QAT) | `…-assistant-mtp` | 60.8% | 12/28 | ⚠️ провалы не воспроизводятся (см. ниже) |
| oMLX | `gemma-4-12b-it-4bit` | — | — | в очереди |

### Ollama + MLX по измерениям

| relevance | selection | arguments | planning | state_tracking | recovery | stopping |
|---:|---:|---:|---:|---:|---:|---:|
| **67** | 100 | 100 | 100 | 93 | 100 | 96 |

Просадка только в `relevance`: `rel_005` (11.1%) и `rel_006` (55.6%) — вызов инструмента там,
где он не нужен (`expected-calls:0` = 63.5%, при 1/2/3+ = 100%). Тот же срез, на котором
сыпались три большие модели в эталонной таблице llama.cpp («общий сбой — вызов инструмента
там, где его быть не должно, rel_005»). Core и OOD одинаковы: 94.8 / 94.8.

## ⚠️ Находка: AX Engine ломает tool-calling в длинном прогоне

Провалы AX — **не качество модели**: во всех 16 провалившихся кейсах `calls=0`, модель
отвечала прозой («я не могу получить доступ к вашему аккаунту»), а в `sel_004` / `arg_003`
утверждала, что действие выполнено, не сделав вызова.

Проверки:

| Проверка | Результат |
|---|---|
| Ручной повтор тех же запросов (rel_002, rel_004, sel_001) | ✅ корректные `tool_calls` |
| Повтор 5 провалившихся кейсов через сам SMAB | ✅ **100.0%** |
| A/B `tool_choice: "auto"` (SMAB шлёт всегда; probe: не поддерживается) | ✅ работает и с флагом, и без |
| Триггер по позиции в прогоне | нет — провалы чередуются с успехами |

Симптом-подсказка: в одном запросе AX выдумал инструмент **текстом** —
`call:weather_tool.get_weather_forecast(...)` — классическое поведение модели, когда описания
инструментов не попали в промпт. Рабочая гипотеза: кэш схемы инструментов не инвалидируется
при смене набора `tools` между запросами (28 разных наборов подряд), часть запросов уходит
с устаревшей/пустой схемой. Отдельно воспроизводится «отвечу по памяти вместо вызова» на
`get_climate_normals` — это уже поведение модели.

## Probe: что реально умеет endpoint

| Проверка | Ollama | AX Engine |
|---|---|---|
| `native_tools` | ✅ 41 с | ✅ **15 с** |
| `tool_roundtrip` | ✅ 9.5 с | ✅ 16 с |
| `parallel_tool_calls` | ✅ 42 с | ✅ 23 с |
| `tool_choice` required / named / none | 🚫 все три | 🚫 все три |
| `json_object` + схемы (vLLM/SGLang/llama.cpp) | 🚫 молча игнорирует | ⚠️ HTTP 502 — пытается, не выдерживает |
| **Итог** | 4 ok / 8 unsupported / 0 error | 4 ok / 5 unsupported / 3 error |

## Воспроизведение

```bash
git clone https://github.com/CacinieP/SMAB ~/Projects/SMAB && cd ~/Projects/SMAB
PYTHONPATH=src python3 -m smab validate
# зависимости отсутствуют (dependencies = []) — запуск из исходников
PYTHONPATH=src python3 -m smab run --model <id> --base-url http://127.0.0.1:<port>/v1 \
  --tool-format native --schema-variant original --temperature 0 --max-tokens 512 --seed 0 \
  --extra-body '{"enable_thinking": false}' --output runs/<name>.json --report runs/<name>.md
python3 summarize.py     # сводка по всем runs/*.json
```

Скрипты: `../run_ax.sh`, `../run_omlx.sh` (старт сервера → probe → run), `../summarize.py`.

## Файлы

- `probe-*.md/json` — матрица возможностей endpoint
- `<backend>-native.md/json` — прогоны SMAB (json содержит полные трейсы)
- `ax-retest.*` — повтор 5 провалившихся кейсов AX (100%)
