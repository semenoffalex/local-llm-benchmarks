---
type: wiki
source: "[[Unsloth Studio Windows Memo 2026-08-25]]"
---

# Unsloth Studio Windows

Установка/эксплуатация Unsloth Studio на Windows 10: сброс пароля, синтаксис PowerShell, права на llama-server.exe, ошибки tool-calling и OOM. Источник — Google AI Mode тред (август 2026). Смежное: [[Llama.cpp Tuning]] (та же машина RTX 4070 TiS + 32 GB).

## Сброс пароля

Три способа:
1. `unsloth studio reset-password` (если глобальный `unsloth` в PATH).
2. Переменная окружения перед запуском: `$env:UNSLOTH_STUDIO_PASSWORD="..."` затем запуск.
3. `unsloth studio --secure --password '...'` (⚠️ виден в `ps`/history — небезопасно).
4. Первый запуск вообще ведёт на `http://127.0.0.1:8888/change-password`.

Логин по умолчанию: **unsloth**, порт **8888**.

## PowerShell: вызов exe по пути с кавычками

Строка в кавычках — не команда. Нужен **call operator `&`**:

```powershell
& "$HOME\.unsloth\studio\unsloth_studio\Scripts\unsloth.exe" studio -p 8888
```

Поиск спрятанного бинарника (инсталлятор кладёт env в скрытую папку профиля):

```powershell
Test-Path "$HOME\.unsloth\studio\unsloth_studio\Scripts\unsloth.exe"
Get-ChildItem -Path C:\Users\<user> -Filter unsloth.exe -Recurse -ErrorAction SilentlyContinue
```

## WinError 5 Access denied на llama-server.exe

Причина: установка запускалась из elevated-терминала → ACL у `\.unsloth\llama.cpp\build\bin\Release\llama-server.exe` только для админа.

- Быстро: перезапустить PowerShell As Administrator.
- Постоянно: `takeown /f "$HOME\.unsloth\llama.cpp" /r /d y` + `icacls "$HOME\.unsloth\llama.cpp" /grant everyone:F /t`.

## Tool-calling: JSON parse error 500

Модель генерирует аргументы tool-call как сырой текст (включая HTML-код с кавычками), llama-server не может распарсить JSON → 500 «Failed to parse tool call arguments as JSON». Это ограничение модели/шаблона, а не Studio; лечится моделью с надёжным tool-call форматом или снижением длины ответа в аргументах.

## OOM при загрузке большой модели (Qwen3.6-27B dense)

Лог `n_ctx_orig_yarn = 262144`: модель резервирует гигантский контекст до старта генерации.

1. Урезать контекст: `--ctx-size 2048..4096`.
2. Снизить GPU Layers (~20–30 из 60+), остальное в RAM.
3. Лёгкие альтернативы: Qwen2.5-14B-Instruct Q4/Q5_K_M; Llama-3-8B / Qwen2.5-7B (6–8 GB).
4. Windows pagefile ≥ 32 GB (sysdm.cpl → Дополнительно → Виртуальная память) для CPU-inference.

## Связанное

[[Llama.cpp Tuning]] · [[API Server Choice Memo 2026-08-25]]
