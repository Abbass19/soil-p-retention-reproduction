# Word report helpers (officer + flextable). Colours follow the team deck.
suppressMessages({library(officer); library(flextable)})
GREEN <- "#2B4A2F"; LINE <- "#D5DECB"; TINT <- "#EFF3E9"
sz <- function(size, ...) fp_text(font.family = "Calibri", font.size = size, ...)
body <- sz(11); bold <- sz(11, bold = TRUE)
jp <- fp_par(text.align = "left", line_spacing = 1.12, padding.bottom = 7)
.n <- new.env(); .n$h <- 0; .n$s <- 0; .n$t <- 0; .n$f <- 0
P <- function(...) doc <<- body_add_fpar(doc, fpar(ftext(paste0(...), body), fp_p = jp))
H1 <- function(t, num = TRUE) { if (num) { .n$h <- .n$h + 1; .n$s <- 0; t <- paste(.n$h, t) }
  doc <<- body_add_par(doc, t, style = "heading 1") }
H2 <- function(t) { .n$s <- .n$s + 1; doc <<- body_add_par(doc, paste0(.n$h, ".", .n$s, " ", t), style = "heading 2") }
# items: "text" or "Bold lead: rest"
BL <- function(items, lead = FALSE) for (t in items) {
  k <- if (lead) regexpr(": ", t) else -1
  runs <- if (k > 0) list(ftext("\u2022  ", body), ftext(substr(t, 1, k + 1), bold), ftext(substring(t, k + 2), body)) else
    list(ftext("\u2022  ", body), ftext(t, body))
  doc <<- body_add_fpar(doc, do.call(fpar, c(runs, list(fp_p = fp_par(padding.left = 14, padding.bottom = 3, line_spacing = 1.08)))))
}
GAP <- function() doc <<- body_add_fpar(doc, fpar(ftext("", sz(5))))
CAP <- function(kind, t, keep) doc <<- body_add_fpar(doc, fpar(ftext(paste0(kind, ". "), sz(10, bold = TRUE, color = GREEN)), ftext(t, sz(10)),
  fp_p = fp_par(padding.top = 4, padding.bottom = if (keep) 4 else 10, keep_with_next = keep)))
TAB <- function(df, caption, widths, left = 1, size = 9.5, hl = NULL) {
  widths <- widths * min(1, 6.25 / sum(widths))   # text width of the page
  .n$t <- .n$t + 1; CAP(paste("Table", .n$t), caption, TRUE)
  f <- flextable(df); f <- font(f, fontname = "Calibri", part = "all"); f <- fontsize(f, size = size, part = "all")
  f <- bg(f, bg = GREEN, part = "header"); f <- color(f, color = "white", part = "header"); f <- bold(f, part = "header")
  f <- border_remove(f); f <- hline(f, border = fp_border(color = LINE, width = .75), part = "body")
  f <- align(f, align = "center", part = "all"); f <- align(f, j = seq_len(left), align = "left", part = "all")
  f <- padding(f, padding.top = 2.5, padding.bottom = 2.5, part = "all"); f <- valign(f, valign = "center", part = "all")
  if (!is.null(hl)) f <- bold(bg(f, i = hl, bg = TINT), i = hl)
  f <- width(f, width = widths); f <- set_table_properties(f, layout = "fixed", opts_word = list(split = FALSE, keep_with_next = TRUE))
  doc <<- body_add_flextable(doc, f, align = "left"); GAP()
}
FIG <- function(file, caption, w, h) {
  .n$f <- .n$f + 1
  doc <<- body_add_fpar(doc, fpar(external_img(file.path("results", file), width = w, height = h, alt = caption), fp_p = fp_par(text.align = "center", keep_with_next = TRUE)))
  CAP(paste("Figure", .n$f), caption, FALSE)
}
