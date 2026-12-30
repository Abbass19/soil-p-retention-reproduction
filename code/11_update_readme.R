# Fills the result table in README.md from results/comparison_table.csv
t <- read.csv("results/comparison_table.csv"); f <- function(x, n) ifelse(is.na(x), "-", formatC(x, format = "f", digits = n))
pm <- function(k, n) paste(f(t[[paste0(k, "_mean")]], n), "±", f(t[[paste0(k, "_sd")]], n))
r <- paste("|", t$model, "|", f(t$paper_R2, 2), "|", pm("R2_cor", 3), "|", f(t$R2_sse_mean, 3), "|", f(t$paper_RMSE, 1), "|", pm("RMSE", 2), "|", f(t$paper_MAE, 1), "|", pm("MAE", 2), "|")
h <- c("| Model | R2 paper | R2 ours (cor²) | R2 ours (1-SSE/SST) | RMSE paper | RMSE ours | MAE paper | MAE ours |", "|---|---|---|---|---|---|---|---|")
out <- unlist(lapply(unique(t$section), function(s) c(paste0("**", s, "**"), "", h, r[t$section == s], "")))
x <- readLines("README.md"); i <- grep("<!-- table -->", x); stopifnot(length(i) == 2)
writeLines(c(x[1:i[1]], out, x[i[2]:length(x)]), "README.md")
