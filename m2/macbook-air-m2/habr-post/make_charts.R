#!/usr/bin/env Rscript
# =============================================================================
# make_charts.R — графики для статьи «Gemma 4 12B как локальный помощник»
# (llama.cpp / Ollama+MLX / mlx-lm / AX Engine на MacBook Air M2 24GB)
#
# Зависимости: R >= 4.2, tidyverse (ggplot2, dplyr, tidyr)
# Запуск:      Rscript make_charts.R          (пишет PNG в ./charts/)
# Данные:      фактические замеры кампании 2026-08 (харнес test_gemma_m2.zsh)
# =============================================================================

suppressPackageStartupMessages({
  library(ggplot2)
  library(dplyr)
  library(tidyr)
})

# Тема Wong (WSJ-стиль) из MiscR — источник: github.com/semenoffalex/MiscR
source("theme_wong.R")

OUT <- file.path("charts")
dir.create(OUT, showWarnings = FALSE, recursive = TRUE)

# Палитра бэкендов (общая для всех графиков)
backend_colors <- c(
  "llama.cpp"  = "#c0392b",
  "mlx-lm"     = "#8e44ad",
  "Ollama+MLX" = "#27ae60",
  "AX Engine"  = "#2980b9",
  "omlx"       = "#e67e22"
)

# ---------------------------------------------------------------------------
# Данные
# ---------------------------------------------------------------------------
ctx_levels <- c("4K", "8K", "16K", "32K")

# wall-time search (сек) по контекстам; NA = не измерено/невозможно
# Данные: единый CSV (замеры кампании 2026-08, харнес test_gemma_m2.zsh)
# Запускать из каталога habr-post/ — файл лежит рядом: data/benchmarks.csv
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

# ---------------------------------------------------------------------------
# 01. Wall-time по бэкендам (log-шкала)
# ---------------------------------------------------------------------------
p_walltime <- walltime |>
  ggplot(aes(x = ctx, y = seconds, color = backend, group = backend)) +
  geom_line(linewidth = 1.1, na.rm = TRUE) +
  geom_point(size = 2.5, na.rm = TRUE) +
  scale_y_log10() +
  scale_color_manual(values = backend_colors) +
  labs(
    title    = "Wall-time по бэкендам: чем больше контекст, тем сильнее разрыв",
    subtitle = "Время полного ответа (search), сек — лог-шкала; поиск — извлечение факта",
    x        = "Контекст (filler + задача), токенов",
    y        = "Время ответа, сек (log)",
    color    = "Бэкенд"
  ) +
  theme_wong(style = "regal", base_size = 13) +
  theme(legend.position = "bottom")
ggsave(file.path(OUT, "01_walltime.png"), p_walltime,
       width = 9, height = 5.2, dpi = 130, bg = "white")

# ---------------------------------------------------------------------------
# 02. Prefill t/s
# ---------------------------------------------------------------------------
p_prefill <- prefill |>
  ggplot(aes(x = ctx, y = tps, color = backend, group = backend)) +
  geom_line(linewidth = 1.1, na.rm = TRUE) +
  geom_point(size = 2.5, na.rm = TRUE) +
  annotate("text", x = "16K", y = 165, size = 3.4, color = "#444",
           label = "оценка: у Ollama+MLX реально выше") +
  annotate("segment", x = "16K", xend = "32K", y = 155, yend = 115,
           arrow = arrow(length = unit(0.15, "cm")), color = "#444", alpha = 0.5) +
  scale_color_manual(values = backend_colors) +
  labs(
    title    = "Префилл — то, что решает отзывчивость ассистента",
    subtitle = "Скорость ингеста промпта, ток/с; llama.cpp падает до 12 на 32K, Ollama+MLX — за сотню",
    x        = "Контекст, токенов",
    y        = "Скорость префилла, ток/с",
    color    = "Бэкенд"
  ) +
  theme_wong(style = "regal", base_size = 13) +
  theme(legend.position = "bottom")
ggsave(file.path(OUT, "02_prefill.png"), p_prefill,
       width = 9, height = 5.2, dpi = 130, bg = "white")

# ---------------------------------------------------------------------------
# 03. Чистая генерация, t/s (с диапазоном)
# ---------------------------------------------------------------------------
p_gen <- gen |>
  ggplot(aes(x = backend, y = tps, fill = backend)) +
  geom_col(alpha = 0.85, width = 0.62) +
  geom_errorbar(aes(ymin = lo, ymax = hi), width = 0.18, linewidth = 0.6) +
  geom_text(aes(label = sprintf("%.1f", tps)), vjust = -1.1, size = 3.8) +
  annotate("text", x = 1.5, y = 8.6, size = 3.2, color = "#555",
           label = "AX Engine: н/д — отвечает 35 токенами (лаконичный режим)") +
  scale_fill_manual(values = backend_colors) +
  coord_cartesian(ylim = c(0, 9.2)) +
  labs(
    title    = "Генерация: MTP даёт ~×1.4–2 к llama.cpp",
    subtitle = "Голый mlx-lm без MTP — медленнее всех; AX не мерился (короткие ответы)",
    x        = NULL,
    y        = "Чистая генерация, ток/с",
    fill     = "Бэкенд"
  ) +
  theme_wong(style = "regal", base_size = 13) +
  theme(legend.position = "none")
ggsave(file.path(OUT, "03_gen.png"), p_gen,
       width = 9, height = 5.2, dpi = 130, bg = "white")

# ---------------------------------------------------------------------------
# 04. Code-тест
# ---------------------------------------------------------------------------
p_code <- code |>
  ggplot(aes(x = ctx, y = seconds, fill = backend)) +
  geom_col(position = position_dodge(width = 0.7), width = 0.6, alpha = 0.85) +
  geom_text(aes(label = paste0(seconds, "s")),
            position = position_dodge(width = 0.7), vjust = -0.5, size = 3.6) +
  scale_fill_manual(values = backend_colors) +
  coord_cartesian(ylim = c(0, 1700)) +
  labs(
    title    = "Code-тест: MTP выигрывает на 8K, проигрывает на 4K",
    subtitle = "Шум thinking-токенов: разброс длины рассуждений у одной модели — до ×2.3",
    x        = "Контекст",
    y        = "Время code-теста, сек",
    fill     = "Бэкенд"
  ) +
  theme_wong(style = "regal", base_size = 13) +
  theme(legend.position = "bottom")
ggsave(file.path(OUT, "04_code.png"), p_code,
       width = 9, height = 5.2, dpi = 130, bg = "white")

# ---------------------------------------------------------------------------
# 05. Thinking-токены (completion @16K, search)
# ---------------------------------------------------------------------------
p_thinking <- thinking |>
  ggplot(aes(x = backend, y = tokens, fill = backend)) +
  geom_col(alpha = 0.85, width = 0.62) +
  geom_text(aes(label = tokens), vjust = -0.5, size = 3.8) +
  scale_fill_manual(values = backend_colors) +
  coord_cartesian(ylim = c(0, 1500)) +
  labs(
    title    = "Thinking-токены: AX отвечает в 38 раз короче Ollama",
    subtitle = "Completion-токенов на один поисковый ответ @16K — вот откуда латентность",
    x        = NULL,
    y        = "Completion-токены на ответ",
    fill     = "Бэкенд"
  ) +
  theme_wong(style = "regal", base_size = 13) +
  theme(legend.position = "none")
ggsave(file.path(OUT, "05_thinking.png"), p_thinking,
       width = 9, height = 5.2, dpi = 130, bg = "white")

# ---------------------------------------------------------------------------
# 06. Prefix reuse (ratio turn1/turn2, одинаковый 8k-префикс)
# ---------------------------------------------------------------------------
p_reuse <- reuse |>
  ggplot(aes(x = backend, y = value, fill = backend)) +
  geom_col(alpha = 0.85, width = 0.55) +
  geom_text(aes(label = sprintf("%.1fx", value)), vjust = -0.5, size = 4) +
  scale_fill_manual(values = backend_colors) +
  coord_cartesian(ylim = c(0, 15)) +
  labs(
    title    = "Prefix reuse: oMLX — единственный с реальным реюзом",
    subtitle = "Ускорение тёплого запроса (тот же 8k-префикс + хвост диалога), ×",
    x        = NULL,
    y        = "Ускорение тёплого запроса, ×"
  ) +
  theme_wong(style = "regal", base_size = 13) +
  theme(legend.position = "none")
ggsave(file.path(OUT, "06_reuse.png"), p_reuse,
       width = 9, height = 5.2, dpi = 130, bg = "white")

cat("charts written to", normalizePath(OUT), "\n")
