# Builds report/Reproduction_Report.docx and .pdf. Every number is read from results/.
source("code/report_helpers.R")
rd <- function(f) read.csv(file.path("results", paste0(f, ".csv")), check.names = FALSE)
tab <- rd("comparison_table"); gap <- rd("gap_effects"); top <- rd("top5_experiment"); vs <- rd("new_models_vs_qrf")
agr <- rd("importance_agreement"); imp <- rd("importance"); lo <- rd("leave_one_continent_out"); ver <- rd("software_versions"); sm <- rd("qrf_seed_summary")
f <- function(x, n) formatC(as.numeric(x), format = "f", digits = n)
sg <- function(x, n) sub("-", "\u2212", sprintf(paste0("%+.", n, "f"), as.numeric(x)))
g <- function(t, m, col, n) f(t[t$model == m, col], n)
pm <- function(t, k, n) paste0(f(t[[paste0(k, "_mean")]], n), " \u00b1 ", f(t[[paste0(k, "_sd")]], n))
QRF <- "QRF (script settings)"; V <- function(p) ver$version[ver$package == p]
doc <- read_docx()
doc <- docx_set_paragraph_style(doc, "heading 1", "heading 1", fp_p = fp_par(padding.top = 14, padding.bottom = 6, keep_with_next = TRUE), fp_t = fp_text(font.family = "Cambria", font.size = 17, bold = TRUE, color = GREEN))
doc <- docx_set_paragraph_style(doc, "heading 2", "heading 2", fp_p = fp_par(padding.top = 8, padding.bottom = 4, keep_with_next = TRUE), fp_t = fp_text(font.family = "Cambria", font.size = 13, bold = TRUE, color = "#3F6B35"))
ctr <- function(t, s, b = FALSE, col = "black", top = 0) doc <<- body_add_fpar(doc, fpar(ftext(t, fp_text(font.family = if (b) "Cambria" else "Calibri", font.size = s, bold = b, color = col)), fp_p = fp_par(text.align = "center", padding.top = top, padding.bottom = 6)))

# ---- title page
ctr("AI4EO Course Project  |  GeoAI in Agriculture", 12, col = "#A9561E", top = 130)
ctr("Reproducing a global map model of soil phosphorus retention", 27, TRUE, GREEN, 16)
ctr("A rerun of the published code and data of McDowell et al. (2026), Scientific Data 13, 1289, with additional models", 13, top = 8)
ctr("Hazar Kais   |   Nada Al Jajieh   |   Abbas Zahereddine", 14, TRUE, top = 70)
ctr("Lebanese University, Master 2 Data Science", 12, top = 14); ctr("Supervised by Dr. Ghandour", 12); ctr("29 December 2026", 12)
doc <- body_add_break(doc)
