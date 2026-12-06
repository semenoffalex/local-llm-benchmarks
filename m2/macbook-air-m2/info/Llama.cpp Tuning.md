---
type: wiki
source: "[[Qwen Llama.cpp Tuning Memo 2026-08-23]]"
---

# Llama.cpp Tuning

Подбор флагов `llama-server` под конкретное железо (RTX 4070 Ti Super 16GB + 32GB DDR5-6000, Windows; MacBook M2 24GB). Проверено живыми бенчмарками, не теорией.

## Ключевые выводы

### KV-кэш и VRAM: математика переполнения
Модель 27B Q4_K_M ≈ 17.5 GB стационарной VRAM. Контекст 100K с FP16 KV-кэшем требует ещё ~25–30 GB → суммарно ~42 GB, что роняет даже 24GB-карту. Для длинного контекста на одной карте — квантованный кэш: `--cache-type-k q8_0 --cache-type-v q4_0` (и аналогично для draft-слоёв спекулятивного декодирования).

### Частичный GPU-offload может быть медленнее CPU (MoE!)
Эмпирика на Qwen3.6-35B-A3B (MoE): без `-ngl` (веса через mmap из DDR5) — **~59 t/s** генерации; с `-ngl 16/26` — падение до **~17.8 t/s**. Причина: MoE активирует малую долю слоёв, а принудительный сплит режет матрицы между VRAM и RAM → трафик через PCIe на каждом токене. Правило: для MoE на быстрой DDR5 пробовать сначала `-ngl` не задавать вообще.

Плотная (dense) модель наоборот: без offload крайне медленна (27B dense частично в RAM ≈ 3–15 t/s), но целиком на 16GB не помещается (~17.5 GB) → компромиссный сплит `-ngl 18` ≈ 12 GB на GPU.

### Сэмплинг для агентного кодинга
- `--temperature 0.0` — жадное декодирование: детерминированный синтаксис, JSON, tool-calls. `top_p/min_p` при этом игнорируются.
- Для чата/креатива наоборот: `--min_p 0.05..0.1` отсекает мусорные токены лучше, чем агрессивный top_k.

### Спекулятивное декодирование (MTP)
Qwen с Multi-Token Prediction: `--spec-type draft-mtp --spec-draft-n-max 2`. На повторяющихся кодовых конструкциях даёт заметный буст t/s.

### Reasoning-флаги
Современный путь: `--reasoning on --reasoning-preserve` (нативные флаги llama.cpp) вместо устаревшего `--chat-template-kwargs '{"preserve_thinking": true}'`.

### Полезные флаги памяти
- `--kv-unified` — единый KV-пул на слоты.
- `--fit on --fit-ctx 4096` — динамическое снижение контекста вместо OOM-краша.
- `--no-mmap` / `--mlock` — фиксация весов в RAM (Mac).
- `-fa on`, `--jinja`, `--alias <name>` — стандартный набор.

## Итоговые конфигурации

### Qwen3.6-35B-A3B MoE на 16GB VRAM + 32GB DDR5 (Windows)
Победитель по скорости: БЕЗ `-ngl`, mmap, single slot:

```
llama-server.exe -m Qwen3.6-35B-A3B-UD-Q4_K_M.gguf \
  --host 0.0.0.0 --port 53618 \
  --parallel 1 -c 32000 \
  --flash-attn on --kv-unified \
  --fit on --fit-ctx 4096 \
  --temperature 0.0 --top_p 1.0 --min_p 0.0 \
  --reasoning on --reasoning-preserve \
  --alias unsloth/Qwen3.6-35B-A3B-GGUF \
  --mmproj mmproj-BF16.gguf
```

### Qwen3.8-27B Dense на той же машине
`-ngl 18 -t 12`, остальное аналогично. Реальный бенчмарк дал лишь ~3.4 t/s — dense-сплит сильно проигрывает MoE-варианту.

## Сравнение архитектур

| Метрика | 35B MoE | 27B Dense |
|---|---|---|
| Optimal -ngl | 0 (mmap/CPU) | 18 (сплит) |
| Генерация | ~40–60 t/s | ~12–18 t/s (сплит), реально измерено ~3.4 |
| Память под контекст | разреженная | линейная |

Вывод: на 16GB VRAM + быстрая DDR5 MoE-модель — «чит-код»; dense брать только для коротких промптов и максимальной точности.

## Windows PowerShell нюансы
- В `.ps1` перенос строки — **backtick `` ` ``**, не caret `^` (caret = cmd.exe). Иначе парсер выдаёт «Missing expression after unary operator '--'».
- LAN-доступ: `--host 0.0.0.0` + правило файрвола:
  `New-NetFirewallRule -DisplayName "Llama.cpp LAN Server" -Direction Inbound -LocalPort 53618 -Protocol TCP -Action Allow`

## Компрессор контекста на MacBook M2
Идея: лёгкая Coder-модель на Mac как сервис суммаризации длинных историй для агента на другом ПК (endpoint `http://<mac-ip>:8080/v1`).

- [[Qwen2.5-Coder-3B-Instruct]] нативно держит только **32 768** токенов (128K — только через YaRN/RoPE: `--rope-freq-scale 0.25`, с риском потери точности >50K).
- Нативные 128K «из коробки»: [[Qwen2.5]]-Coder/Instruct от **7B** и выше, Llama-3-8B-Instruct.
- На M2 24GB: 7B Q8_0 + 128K FP16 KV-кэш (GQA) ≈ 15–20 GB Unified Memory — помещается.

## Методология бенчмаркинга
PowerShell-скрипт (`Compare-Models.ps1`): Start-Process сервера с профилем аргументов → warm-up запрос к `/completion` → замер Stopwatch второго запроса → чтение `/metrics` → Stop-Process → лог в файл. Сравнивать модели/профили строго последовательно на одном железе.

## Gemma 4 12B на Mac M2 24GB: 30 tok/sec

Скорость генерации ограничена пропускной способностью памяти. Базовый M2 — 100 GB/s; Q4_K_M Gemma 4 12B ≈ 8 GB → теоретический потолок ~12.5 tok/s, стандартный llama.cpp/Ollama реально даёт **15–20 tok/s**.

Чтобы превысить 30 tok/s:
- **MLX вместо GGUF** — нативный Apple-фреймворк, эффективнее использует GPU tile memory (веса `mlx-community/gemma-4-12b-it-4bit`).
- **Multi-Token Prediction / спекулятивное декодирование** — буст ×1.4–2.
- **Термалка:** fanless MacBook Air троттлит −15–20% после нескольких минут; нужен активный обдув (mini/Pro).

Ожидаемые скорости (M2 24GB):

| Квант | Фреймворк | tok/s | Память |
|---|---|---|---|
| Q4_K_M | llama.cpp/Ollama | 15–20 | ~8.5 GB |
| 4-bit | MLX + MTP | 30–45 | ~8.5 GB |
| Q8_0 | MLX-LM | 12–18 | ~14 GB |

⚠️ Заявленные цифры из ответа AI Mode не проверены живым бенчмарком; «обойти потолок 100 GB/s» алгоритмически сомнительно — вероятнее, оценка MLX-скоростей завышена.

## Выбор API-сервера под Hermes Desktop (RTX 4070 TiS, июнь 2026, AI Mode)

Сравнение LM Studio / Unsloth Studio / чистый llama.cpp как бэкенд для агентных workflow:

- **LM Studio** — зрелый OpenAI-compatible Local Server (CORS, prompt prefixing, Python/TS SDK), стабилен в длинных agent-циклах; Electron-GUI ест до ~1 GB VRAM. Closed source, бесплатно для личного использования.
- **Unsloth Studio** — open-source (AGPL UI / Apache core), фокус fine-tune→API пайплайн и агентные задачи: self-healing tool calling, нативный code execution; Triton-kernels → ~40% меньше памяти под обвязку.
- **Чистый llama.cpp (`llama-server`)** — лучший вариант для максимизации VRAM/контекста/стабильности: GUI-обвязки сами построены на llama.cpp, CLI-сервер освобождает ~1 GB VRAM под модель.

Вердикт для связки с Hermes Desktop: LM Studio — если нужна стабильность «из коробки»; llama.cpp напрямую — если важен каждый гигабайт VRAM и максимальный контекст.

## TurboQuant llama.cpp на Windows 10

Fork llama.cpp с TurboQuant-кернелами (комьюнити: github.com/TheTom/llama-cpp-turboquant). Сборка из исходников:

1. Пререквизиты: Git, Python 3.10/3.11 (Add to PATH), VS Build Tools («Desktop development with C++», MSVC v143 + SDK), CUDA Toolkit 12.1+ (Express install).
2. `git clone <repo>` → `mkdir build && cd build`.
3. `cmake .. -G "Visual Studio 17 2022" -A x64 -DGGML_CUDA=ON` → `cmake --build . --config Release` → бинарники в `bin\Release`.
4. Проверка: `llama-server.exe --version` (упоминание CUDA backend).
5. Квантизация: `llama-quantize.exe model.safetensors out.gguf Q4_K_M`.

⚠️ Ответ AI Mode содержит артефакты: URL клона оборван (`https://github.com` без репозитория), в cmake-флаге опечатка `-GGuid=` вместо `-G`, а `.bat`-пример использует устаревший синтаксис флагов (`--flash-attn` без значения, `--context-shift`). Сверять с актуальным README форка перед использованием.

## Related
- [[Unsloth Studio Windows]]
- [[Ollama RPi5]]
- [[Qwen Llama.cpp Tuning Memo 2026-08-23]]
- [[Hermes Agent]]
