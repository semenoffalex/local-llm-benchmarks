# Unsloth Studio Windows Memo 2026-08-25

Харвест Google AI Mode треда (share.google/aimode/gsIbTH8oW6abtyqT3, 7 ходов, 3 августа 2026): эксплуатация Unsloth Studio на Windows 10.

## Digest — Q&A треда

1. **Reset password** — три метода: `unsloth studio reset-password`; `$env:UNSLOTH_STUDIO_PASSWORD`; `--secure --password` (небезопасно, видно в ps/history). Первый запуск → страница change-password.
2. **`.\\unsloth_studio\\Scripts... not recognized`** — неверный путь; Test-Path, activate venv, или bypass через env var.
3. **Test-Path False, env var не помогла** — инсталлятор прячет окружение в скрытую папку профиля; поиск через Get-ChildItem -Recurse; запуск по полному пути с `-p 8888`.
4. **«Unexpected token 'studio'»** — кавычечный путь ≠ команда; нужен call operator `&` перед путём.
5. **WinError 5 на llama-server.exe** — установка из elevated-терминала оставила admin-only ACL; фиксы: PowerShell as Admin либо takeown+icacls.
6. **500 Failed to parse tool call arguments as JSON** — модель вставляет HTML/сырой код в аргументы tool-call; parse_error.101 missing closing quote. Ограничение модели/шаблона.
7. **llama-server exit 1 на Qwen3.6-27B** (`n_ctx_orig_yarn = 262144`) — OOM из-за гигантского дефолтного контекста; фиксы: `--ctx-size 2048`, снизить GPU layers, легче модель (Qwen2.5-14B/7B, Llama-3-8B), pagefile 32GB.

## Manual — happy path

Запуск Unsloth Studio на Windows без боли:

```powershell
$env:UNSLOTH_STUDIO_PASSWORD="..."
& "$HOME\.unsloth\studio\unsloth_studio\Scripts\unsloth.exe" studio --host 0.0.0.0 -p 8888 --ctx-size 4096
```

Если llama-server падает с Access denied: takeown + icacls на `.unsloth\llama.cpp`.
Если OOM: `--ctx-size`, меньше GPU layers, pagefile 32 GB.

## Timeline

1. Share-URL выкачан → тред из 7 ходов (все от 3 августа 2026).
2. Поиск vault по unsloth → упоминания в [[Llama.cpp Tuning]], [[Ollama RPi5]], [[API Server Choice Memo 2026-08-25]], но отдельной wiki по эксплуатации Unsloth Studio нет.
3. Создана новая wiki [[Unsloth Studio Windows]]; кросс-линк с [[Llama.cpp Tuning]] (смежная машина/инструменты). Отдельный memo.

## Already known

— «Сэмплирование», «Полезные флаги памяти», «Windows PowerShell нюансы» в [[Llama.cpp Tuning]] частично пересекаются (PowerShell backtick vs caret); новые разделы их не повторяют.

## Conflicts

— нет.
