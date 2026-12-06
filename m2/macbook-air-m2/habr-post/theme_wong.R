# theme_wong — ggplot2 theme inspired by Dona M. Wong,
# "The Wall Street Journal Guide to Information Graphics"
#
# Principles reflected here:
# - Maximize data-ink: no chartjunk, no heavy frames, no 3D
# - Sans-serif type; clear hierarchy (title > axis > caption)
# - Soft neutrals for non-data ink; color reserved for data
# - Light horizontal gridlines only; no vertical clutter
# - Muted axis lines and ticks
#
# Styles:
#   regal — purple #542785 + gold #CE8A14 (white ground)
#   sf    — charcoal #333333 + orange #FFAA01 (white ground)
#
# Typography by platform:
#   Ubuntu:  font-family: Verdana, "DejaVu Sans", "Bitstream Vera Sans",
#            Geneva, sans-serif; letter-spacing: -0.04em;
#   Windows / macOS: Tahoma (no tight letter-spacing)
#
# Ubuntu letter-spacing needs {marquee} (tracking in 1/1000 em).
# Without it, the Ubuntu font stack still applies via element_text().

library(ggplot2)

# ---- Palettes ----------------------------------------------------------------

#' Named Wong style palettes
wong_palettes <- list(
  regal = list(
    primary      = "#542785",  # R84  G39  B133
    secondary    = "#CE8A14",  # R206 G138 B20
    purple       = "#542785",  # alias
    gold         = "#CE8A14",  # alias
    primary_light   = "#8B6BB0",
    primary_pale    = "#C4B5D9",
    secondary_light = "#E0B45C",
    secondary_pale  = "#F0D9A8",
    purple_light = "#8B6BB0",
    purple_pale  = "#C4B5D9",
    gold_light   = "#E0B45C",
    gold_pale    = "#F0D9A8",
    ink          = "#333333",
    ink_light    = "#666666",
    grid         = "#D9D9D9",
    axis         = "#B3B3B3",
    panel        = "#FFFFFF",
    plot         = "#FFFFFF"
  ),
  sf = list(
    # Brand stripe: dark + orange as data ink; white ground (like regal)
    primary      = "#333333",  # charcoal / black band
    secondary    = "#FFAA01",  # orange band
    orange       = "#FFAA01",
    yellow       = "#FFDD44",  # accent from stripe (tints only)
    primary_light   = "#666666",
    primary_pale    = "#999999",
    secondary_light = "#FFC14D",
    secondary_pale  = "#FFD999",
    ink          = "#333333",
    ink_light    = "#666666",
    grid         = "#D9D9D9",
    axis         = "#B3B3B3",
    panel        = "#FFFFFF",
    plot         = "#FFFFFF"
  )
)

#' Resolve a style palette
#' @param style `"regal"` or `"sf"`; default = current session style
#' @return Named list of colours
wong_style_colors <- function(style = wong_current_style()) {
  style <- match.arg(style, c("regal", "sf"))
  wong_palettes[[style]]
}

#' Current Wong style (`"regal"` or `"sf"`)
wong_current_style <- function() {
  style <- getOption("wong.style", "regal")
  if (!style %in% c("regal", "sf")) {
    style <- "regal"
  }
  style
}

#' Apply style defaults: option, wong_colors, geom defaults
#'
#' Called by [theme_wong()]. After this, bare `scale_*_wong()` and
#' unmapped geom colours/fills follow the style — no manual args needed.
#' @param style `"regal"` or `"sf"`
#' @return Invisibly, the colour list
wong_set_style <- function(style = c("regal", "sf")) {
  style <- match.arg(style)
  options(wong.style = style)
  cols <- wong_style_colors(style)
  # Keep wong_colors in sync for any code that reads it
  wong_colors <<- cols
  # Unmapped geoms pick up the style primary / panel automatically
  set_geom <- function(geom, ...) {
    tryCatch(
      update_geom_defaults(geom, list(...)),
      error = function(e) invisible(NULL)
    )
  }
  set_geom("line",      colour = cols$primary)
  set_geom("path",      colour = cols$primary)
  set_geom("point",     colour = cols$primary)
  set_geom("hline",     colour = cols$primary)
  set_geom("vline",     colour = cols$primary)
  set_geom("abline",    colour = cols$primary)
  set_geom("smooth",    colour = cols$primary, fill = cols$primary_pale)
  set_geom("col",       fill = cols$primary, colour = NA)
  set_geom("bar",       fill = cols$primary, colour = NA)
  set_geom("density",   fill = cols$primary, colour = cols$primary)
  set_geom("boxplot",   fill = cols$secondary, colour = cols$ink)
  set_geom("violin",    fill = cols$secondary, colour = cols$ink)
  set_geom("ribbon",    fill = cols$primary_pale, colour = NA)
  set_geom("area",      fill = cols$primary, colour = NA)
  invisible(cols)
}

# Session palette (updated by wong_set_style / theme_wong)
wong_colors <- wong_style_colors("regal")
wong_set_style("regal")

#' Discrete Wong palette for a style (primary / secondary first, then tints)
#' @param n Number of colors (1–6)
#' @param style `"regal"` or `"sf"`; default = current session style
wong_pal <- function(n = 2, style = wong_current_style()) {
  style <- match.arg(style, c("regal", "sf"))
  cols <- wong_style_colors(style)
  out <- c(
    cols$primary,
    cols$secondary,
    cols$primary_light,
    cols$secondary_light,
    cols$primary_pale,
    cols$secondary_pale
  )
  if (n > length(out)) {
    warning("wong_pal: requested ", n, " colors; recycling after 6.")
    out <- rep(out, length.out = n)
  }
  out[seq_len(n)]
}

# ---- Typography --------------------------------------------------------------

#' Ubuntu CSS font-family stack
wong_font_stack_ubuntu <- c(
  "Verdana",
  "DejaVu Sans",
  "Bitstream Vera Sans",
  "Geneva",
  "sans-serif"
)

#' Default family on Windows and macOS
wong_font_stack_desktop <- c("Tahoma", "sans-serif")

#' Ubuntu CSS letter-spacing in em (−0.04em); unused on Win/macOS
wong_letter_spacing_em <- -0.04

#' textshaping / marquee tracking units (1/1000 em)
wong_tracking <- as.integer(round(wong_letter_spacing_em * 1000))  # -40

#' Detect theme platform: "ubuntu", "macos", "windows", or "linux"
#' @return Character scalar
wong_platform <- function() {
  sys <- Sys.info()[["sysname"]]
  if (identical(sys, "Darwin")) {
    return("macos")
  }
  if (identical(sys, "Windows")) {
    return("windows")
  }
  if (identical(sys, "Linux")) {
    os_release <- "/etc/os-release"
    if (file.exists(os_release)) {
      info <- paste(readLines(os_release, warn = FALSE), collapse = "\n")
      if (grepl("(^|\\n)ID=ubuntu\\b", info, ignore.case = TRUE) ||
          grepl("Ubuntu", info, ignore.case = TRUE)) {
        return("ubuntu")
      }
    }
    return("linux")
  }
  "other"
}

#' TRUE when Ubuntu CSS letter-spacing should be applied
wong_use_letter_spacing <- function(platform = wong_platform()) {
  identical(platform, "ubuntu")
}

#' Font stack for the current (or given) platform
wong_font_stack_for <- function(platform = wong_platform()) {
  if (identical(platform, "ubuntu") || identical(platform, "linux")) {
    wong_font_stack_ubuntu
  } else {
    # Windows, macOS, and other: Tahoma
    wong_font_stack_desktop
  }
}

#' Resolve first installed family from a stack
#' @param stack Character vector of font family names
#' @return A single family name usable by ggplot2 / systemfonts
wong_resolve_family <- function(stack = wong_font_stack_for()) {
  generic <- c("sans-serif", "sans", "serif", "monospace")
  if (!requireNamespace("systemfonts", quietly = TRUE)) {
    return("sans")
  }
  available <- unique(systemfonts::system_fonts()$family)
  available_lc <- tolower(available)
  for (f in stack) {
    if (tolower(f) %in% generic) {
      return("sans")
    }
    hit <- available[available_lc == tolower(f)]
    if (length(hit) > 0) {
      return(hit[[1]])
    }
  }
  "sans"
}

#' Build a marquee style set with Ubuntu tracking + family
#' @keywords internal
wong_marquee_styles <- function(family, colour, weight = "normal",
                                tracking = wong_tracking) {
  ss <- marquee::classic_style(body_font = family)
  ss <- marquee::modify_style(
    ss, "base",
    family = family,
    tracking = tracking
  )
  marquee::modify_style(
    ss, "body",
    family = family,
    tracking = tracking,
    color = colour,
    weight = weight
  )
}

#' Text element: Ubuntu gets letter-spacing via {marquee}; Win/macOS use Tahoma
#' @keywords internal
wong_element_text <- function(colour = wong_colors$ink,
                              size = NULL,
                              face = "plain",
                              family = NULL,
                              hjust = NULL,
                              vjust = NULL,
                              angle = NULL,
                              margin = NULL,
                              letter_spacing = wong_use_letter_spacing(),
                              ...) {
  if (is.null(family)) family <- wong_resolve_family()
  weight <- if (face %in% c("bold", "bold.italic")) "bold" else "normal"

  if (isTRUE(letter_spacing) && requireNamespace("marquee", quietly = TRUE)) {
    args <- list(
      style = wong_marquee_styles(family, colour, weight, tracking = wong_tracking),
      width = NA,
      ...
    )
    if (!is.null(size))   args$size   <- size
    if (!is.null(hjust))  args$hjust  <- hjust
    if (!is.null(vjust))  args$vjust  <- vjust
    if (!is.null(angle))  args$angle  <- angle
    if (!is.null(margin)) args$margin <- margin
    return(do.call(marquee::element_marquee, args))
  }

  element_text(
    family = family,
    colour = colour,
    size = size,
    face = face,
    hjust = hjust,
    vjust = vjust,
    angle = angle,
    margin = margin,
    ...
  )
}

# ---- Theme -------------------------------------------------------------------

#' Wong / WSJ-inspired ggplot2 theme
#'
#' Sets the session style (geom defaults + `wong_colors` + `options(wong.style)`)
#' and returns the theme **together with** colour and fill scales, so
#' `p + theme_wong(style = "sf")` is enough to restyle mapped aesthetics.
#' No need to pass palette args by hand in demos.
#'
#' @param style `"regal"` (purple/gold) or `"sf"` (charcoal/orange)
#' @param base_size Base font size
#' @param base_family Font family; default from [wong_resolve_family]
#' @param grid Show light horizontal major gridlines (Wong default: yes)
#' @param axis_lines Draw bottom/left axis lines
#' @param letter_spacing Apply Ubuntu CSS letter-spacing; default only on Ubuntu
#' @param axis_titles Axis titles (`labs(x/y)`). `TRUE`/`FALSE`, or `"x"`/`"y"`
#'   (or `c("x","y")`) to show only selected axes.
#' @param axis_text Tick labels. Same `TRUE`/`FALSE`/`"x"`/`"y"` API as
#'   `axis_titles`.
#' @param scales If `TRUE` (default), also attach discrete colour + fill scales
#'   for the active style so `+ theme_wong(style = ...)` restyles data ink.
#' @export
theme_wong <- function(style = c("regal", "sf"),
                       base_size = 11,
                       base_family = wong_resolve_family(),
                       grid = TRUE,
                       axis_lines = TRUE,
                       letter_spacing = wong_use_letter_spacing(),
                       axis_titles = TRUE,
                       axis_text = TRUE,
                       scales = TRUE) {
  style <- match.arg(style)
  cols <- wong_set_style(style)
  half_line <- base_size / 2
  txt <- function(...) {
    wong_element_text(..., family = base_family, letter_spacing = letter_spacing)
  }
  show_axis <- function(which, axis) {
    if (isTRUE(which)) {
      return(TRUE)
    }
    if (isFALSE(which) || is.null(which)) {
      return(FALSE)
    }
    axis %in% tolower(as.character(which))
  }
  el_or_blank <- function(show, element) {
    if (isTRUE(show)) element else element_blank()
  }

  th <- theme_bw(base_size = base_size, base_family = base_family) %+replace%
    theme(
      # ---- Text hierarchy ----------------------------------------------------
      text = element_text(family = base_family),
      plot.title = txt(
        colour = cols$ink,
        face = "bold",
        size = rel(1.25),
        hjust = 0,
        margin = margin(b = half_line)
      ),
      plot.subtitle = txt(
        colour = cols$ink_light,
        size = rel(0.95),
        hjust = 0,
        margin = margin(b = base_size)
      ),
      plot.caption = txt(
        colour = cols$ink_light,
        size = rel(0.75),
        hjust = 0,
        margin = margin(t = half_line)
      ),

      # ---- Axes --------------------------------------------------------------
      axis.title = txt(
        colour = cols$ink_light,
        size = rel(0.9)
      ),
      axis.title.x = el_or_blank(
        show_axis(axis_titles, "x"),
        txt(
          colour = cols$ink_light,
          size = rel(0.9),
          margin = margin(t = half_line)
        )
      ),
      axis.title.y = el_or_blank(
        show_axis(axis_titles, "y"),
        txt(
          colour = cols$ink_light,
          size = rel(0.9),
          angle = 90,
          margin = margin(r = half_line)
        )
      ),
      axis.text = txt(
        colour = cols$ink,
        size = rel(0.85)
      ),
      axis.text.x = el_or_blank(
        show_axis(axis_text, "x"),
        txt(colour = cols$ink, size = rel(0.85))
      ),
      axis.text.y = el_or_blank(
        show_axis(axis_text, "y"),
        txt(colour = cols$ink, size = rel(0.85))
      ),
      axis.ticks = element_line(colour = cols$axis, linewidth = 0.3),
      axis.ticks.length = unit(half_line / 2.5, "pt"),
      axis.line = if (axis_lines) {
        element_line(colour = cols$axis, linewidth = 0.4)
      } else {
        element_blank()
      },

      # ---- Panel / grid (horizontal only) ------------------------------------
      panel.background = element_rect(fill = cols$panel, colour = NA),
      panel.border = element_blank(),
      panel.grid.major.x = element_blank(),
      panel.grid.minor = element_blank(),
      panel.grid.major.y = if (grid) {
        element_line(colour = cols$grid, linewidth = 0.3)
      } else {
        element_blank()
      },

      # ---- Plot --------------------------------------------------------------
      plot.background = element_rect(fill = cols$plot, colour = NA),
      plot.margin = margin(
        t = base_size, r = base_size,
        b = base_size, l = base_size
      ),

      # ---- Legend (minimal chrome) -------------------------------------------
      legend.background = element_blank(),
      legend.key = element_blank(),
      legend.title = txt(
        colour = cols$ink_light,
        size = rel(0.85),
        face = "bold"
      ),
      legend.text = txt(
        colour = cols$ink,
        size = rel(0.85)
      ),
      legend.position = "bottom",
      legend.justification = "left",
      legend.margin = margin(t = half_line),

      # ---- Facets ------------------------------------------------------------
      strip.background = element_blank(),
      strip.text = txt(
        colour = cols$ink,
        face = "bold",
        size = rel(0.9),
        hjust = 0,
        margin = margin(b = half_line / 2)
      ),

      complete = TRUE
    )

  if (!isTRUE(scales)) {
    return(th)
  }

  # Bundle so ggplot_add can strip axes automatically for coord_polar (pies)
  structure(
    list(theme = th, with_scales = TRUE),
    class = "theme_wong_bundle"
  )
}

#' Map a fixed colour to a Wong palette role (primary, panel, …)
#' @keywords internal
wong_colour_role <- function(colour) {
  if (is.null(colour) || length(colour) < 1 || is.na(colour[[1]])) {
    return(NULL)
  }
  if (!is.character(colour) && !is.factor(colour)) {
    return(NULL)
  }
  hex <- toupper(as.character(colour[[1]]))
  data_roles <- c(
    "primary", "secondary", "primary_light", "primary_pale",
    "secondary_light", "secondary_pale"
  )
  neutral_roles <- c("ink", "ink_light", "grid", "axis", "panel", "plot")
  alias_role <- c(
    purple = "primary", gold = "secondary",
    orange = "secondary", yellow = "secondary_light",
    purple_light = "primary_light", purple_pale = "primary_pale",
    gold_light = "secondary_light", gold_pale = "secondary_pale"
  )
  find_role <- function(roles) {
    for (pal in wong_palettes) {
      for (role in roles) {
        val <- pal[[role]]
        if (!is.null(val) && toupper(val) == hex) {
          return(role)
        }
      }
      for (alias in names(alias_role)) {
        if (!alias_role[[alias]] %in% roles) {
          next
        }
        val <- pal[[alias]]
        if (!is.null(val) && toupper(val) == hex) {
          return(alias_role[[alias]])
        }
      }
    }
    NULL
  }
  # Prefer data ink over neutrals (#333333 is both sf primary and ink)
  role <- find_role(data_roles)
  if (!is.null(role)) {
    return(role)
  }
  find_role(neutral_roles)
}

#' Restyle fixed (unmapped) fill/colour on layers to the active Wong palette
#' @keywords internal
wong_recolour_layers <- function(plot) {
  cols <- wong_style_colors()
  plot$layers <- lapply(plot$layers, function(layer) {
    params <- as.list(layer$aes_params)
    changed <- FALSE
    for (aes_name in c("fill", "colour", "color")) {
      role <- wong_colour_role(params[[aes_name]])
      if (is.null(role)) {
        next
      }
      new_col <- cols[[role]]
      if (is.null(new_col) || identical(params[[aes_name]], new_col)) {
        next
      }
      params[[aes_name]] <- new_col
      changed <- TRUE
    }
    if (!changed) {
      return(layer)
    }
    # Clone layer so the original plot object is not mutated in place
    new_layer <- ggproto(NULL, layer)
    new_layer$aes_params <- params
    new_layer
  })
  plot
}

#' @export
ggplot_add.theme_wong_bundle <- function(object, plot, object_name) {
  th <- object$theme
  # Pies / polar charts: no axis titles, ticks, lines, or grid — ever
  if (inherits(plot$coordinates, "CoordPolar")) {
    th <- th + theme(
      axis.title = element_blank(),
      axis.title.x = element_blank(),
      axis.title.y = element_blank(),
      axis.text = element_blank(),
      axis.text.x = element_blank(),
      axis.text.y = element_blank(),
      axis.ticks = element_blank(),
      axis.ticks.x = element_blank(),
      axis.ticks.y = element_blank(),
      axis.line = element_blank(),
      axis.line.x = element_blank(),
      axis.line.y = element_blank(),
      panel.grid = element_blank(),
      panel.grid.major = element_blank(),
      panel.grid.minor = element_blank(),
      panel.grid.major.x = element_blank(),
      panel.grid.major.y = element_blank(),
      panel.grid.minor.x = element_blank(),
      panel.grid.minor.y = element_blank()
    )
  }
  # Fixed geom colours (e.g. fill = wong_colors$primary) follow the new style
  plot <- wong_recolour_layers(plot)
  plot <- plot + th
  if (isTRUE(object$with_scales)) {
    plot <- plot + scale_colour_wong() + scale_fill_wong()
  }
  plot
}

# ---- Scales ------------------------------------------------------------------

#' Discrete colour scale (active Wong style from [theme_wong])
#' @param style Ignored; set style via [theme_wong] only. Kept so old
#'   `scale_*_wong(style = ...)` calls do not error.
scale_colour_wong <- function(style = NULL, ...) {
  style <- wong_current_style()
  discrete_scale(
    "colour",
    palette = function(n) wong_pal(n, style = style),
    ...
  )
}

#' Discrete fill scale (active Wong style from [theme_wong])
#' @param style Ignored; set style via [theme_wong] only.
scale_fill_wong <- function(style = NULL, ...) {
  style <- wong_current_style()
  discrete_scale(
    "fill",
    palette = function(n) wong_pal(n, style = style),
    ...
  )
}

#' Both discrete colour and fill scales for the active style
#' @param style Ignored; set style via [theme_wong] only.
#' @return A list of two scales (ggplot2 accepts list addition)
scale_wong <- function(style = NULL, ...) {
  list(scale_colour_wong(...), scale_fill_wong(...))
}

#' Continuous colour scale (active Wong style)
#' @param style Ignored; set style via [theme_wong] only.
scale_colour_wong_c <- function(style = NULL, ...) {
  cols <- wong_style_colors()
  scale_colour_gradient(low = cols$primary, high = cols$secondary, ...)
}

#' Continuous fill scale (active Wong style)
#' @param style Ignored; set style via [theme_wong] only.
scale_fill_wong_c <- function(style = NULL, ...) {
  cols <- wong_style_colors()
  scale_fill_gradient(low = cols$primary, high = cols$secondary, ...)
}

#' Both continuous colour and fill scales
#' @param style Ignored; set style via [theme_wong] only.
scale_wong_c <- function(style = NULL, ...) {
  list(scale_colour_wong_c(...), scale_fill_wong_c(...))
}


# ---- Demo (run interactively) ------------------------------------------------

if (identical(environment(), globalenv()) && interactive()) {
  set.seed(1)
  d <- data.frame(
    category = rep(c("A", "B", "C", "D"), each = 2),
    series   = rep(c("Primary", "Secondary"), 4),
    value    = c(42, 28, 35, 22, 50, 31, 18, 12)
  )

  ggplot(d, aes(category, value, fill = series)) +
    geom_col(position = position_dodge(width = 0.7), width = 0.65) +
    labs(
      title = "Example chart with theme_wong()",
      subtitle = "Defaults only — style from theme_wong()",
      x = NULL,
      y = "Value",
      fill = NULL,
      caption = "Inspired by Dona M. Wong, WSJ Guide to Information Graphics"
    ) +
    theme_wong()
}
