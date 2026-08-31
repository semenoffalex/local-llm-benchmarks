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

OUT <- file.path("charts")
dir.create(OUT, showWarnings = FALSE, recursive = TRUE)

# Палитра бэкендов (общая для всех графиков)
backend_colors <- c(
  "llama.cpp"  = "#c0392b",
  "mlx-lm"     = "#8e44ad",
  "Ollama+MLX" = "#27ae60",
  "AX Engine"  = "#2980b9"
)

# ---------------------------------------------------------------------------
# Данные
# ---------------------------------------------------------------------------
ctx_levels <- c("4K", "8K", "16K", "32K")

# wall-time search (сек) по контекстам; NA = не измерено/невозможно
walltime <- tibble::tribble(
  ~ctx,        ~llama.cpp, ~mlx.lm, ~Ollama.MLX, ~AX.Engine,
  "4K",        66.5,       NA,      NA,          57.3,
  "8K",        128.5,      445.8,   NA,          147.5,
  "16K",       708,        669,     364,         267,
  "32K",       2413,       1257,    658,         NA
) |>
  pivot_longer(-ctx, names_to = "backend", values_to = "seconds") |>
  mutate(
    ctx     = factor(ctx, levels = ctx_levels),
    backend = recode(backend,
      llama.cpp  = "llama.cpp",
      mlx.lm     = "mlx-lm",
      Ollama.MLX = "Ollama+MLX",
      AX.Engine  = "AX Engine")
  )

# prefill t/s по контекстам (Ollama+MLX — нижняя граница оценки)
prefill <- tibble::tribble(
  ~ctx,        ~llama.cpp, ~mlx.lm, ~Ollama.MLX, ~AX.Engine,
  "4K",        99,         NA,      NA,          65,
  "8K",        54,         NA,      NA,          43,
  "16K",       20,         25,      100,         49,
  "32K",       12,         25,      100,         NA
) |>
  pivot_longer(-ctx, names_to = "backend", values_to = "tps") |>
  mutate(
    ctx     = factor(ctx, levels = ctx_levels),
    backend = recode(backend,
      llama.cpp  = "llama.cpp",
      mlx.lm     = "mlx-lm",
      Ollama.MLX = "Ollama+MLX",
      AX.Engine  = "AX Engine")
  )

# чистая генерация, t/s (диапазоны из замеров)
gen <- tibble::tribble(
  ~backend,       ~tps, ~lo, ~hi,
  "llama.cpp",    3.5,  2.6, 4.1,
  "mlx-lm",       2.3,  2.0, 2.6,
  "Ollama+MLX",   5.0,  4.0, 8.0
) |>
  mutate(backend = factor(backend, levels = names(backend_colors)))

# code-тест, сек (llama.cpp vs Ollama+MLX)
code <- tibble::tribble(
  ~ctx, ~backend,     ~seconds,
  "4K", "llama.cpp",  453,
  "4K", "Ollama+MLX", 666,
  "8K", "llama.cpp",  1539,
  "8K", "Ollama+MLX", 642
) |>
  mutate(
    ctx     = factor(ctx, levels = c("4K", "8K")),
    backend = factor(backend, levels = names(backend_colors))
  )

# completion-токены на ответ (search @16K)
thinking <- tibble::tribble(
  ~backend,    ~tokens,
  "AX Engine", 35,
  "llama.cpp", 164,
  "mlx-lm",    304,
  "Ollama+MLX", 1337
) |>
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
  theme_minimal(base_size = 13) +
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
  theme_minimal(base_size = 13) +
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
  theme_minimal(base_size = 13) +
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
  theme_minimal(base_size = 13) +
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
  theme_minimal(base_size = 13) +
  theme(legend.position = "none")
ggsave(file.path(OUT, "05_thinking.png"), p_thinking,
       width = 9, height = 5.2, dpi = 130, bg = "white")

cat("charts written to", normalizePath(OUT), "\n")
