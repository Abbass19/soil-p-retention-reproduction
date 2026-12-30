# Step 2 check: the script passes text predictors to randomForest as character columns.
# randomForest turns them into integer codes separately for each data frame, so a
# category's code depends on which other categories are in that data frame.
# Compares predictions with the script's coding and with the training codes.
suppressMessages(library(quantregForest)); library(rsample)
d <- data.table::fread("data/Pretention_data_Residuals.csv", data.table = FALSE)
xv <- setdiff(names(d), c("P_retention", "predictedPRet", "residualsPRet", "UID", "Lat", "Long", "CONTINENT"))
tv <- xv[sapply(d[xv], is.character)]
cat(length(xv), "predictors; text:", paste(tv, collapse = ", "), "\n")
recode <- function(new, train) { for (k in tv) new[[k]] <- as.integer(factor(new[[k]], levels = levels(factor(train[[k]])))); new }
met <- function(o, p) c(r2 = cor(o, p)^2, NSE = 1 - sum((o - p)^2) / sum((o - mean(o))^2),
                        RMSE = sqrt(mean((o - p)^2)), MAE = mean(abs(o - p)))

cat("\n70/30 split, test-set median predictions\n")
for (s in 1:3) {
  set.seed(s)
  sp <- initial_split(d, prop = 0.7, strata = CONTINENT); tr <- training(sp); te <- testing(sp)
  m <- quantregForest(tr[xv], tr$P_retention, ntree = 150)
  rc <- recode(te[xv], tr); ok <- complete.cases(rc)
  a <- predict(m, te[xv], what = 0.5); b <- predict(m, rc[ok, ], what = 0.5)
  shifted <- sapply(tv, function(k) sum(as.integer(factor(te[[k]])) != rc[[k]], na.rm = TRUE))
  cat("seed", s, "| test rows", nrow(te), "| rows with a category unseen in training:", sum(!ok), "\n  rows with shifted code: ")
  cat(paste(names(shifted), shifted, sep = "=", collapse = ", "), "\n")
  print(round(rbind(script_coding = met(te$P_retention[ok], a[ok]), training_codes = met(te$P_retention[ok], b)), 3))
}

cat("\nFull-data fit predicted continent by continent (as the script does for the global grid)\n")
set.seed(1); m <- quantregForest(d[xv], d$P_retention, ntree = 150)
ref <- predict(m, d[xv], what = 0.5)
print(t(sapply(split(seq_len(nrow(d)), d$CONTINENT), function(i) {
  p <- predict(m, d[i, xv], what = 0.5)
  c(n = length(i), mean_abs_change = round(mean(abs(p - ref[i])), 2), pct_rows_changed_over_5 = round(100 * mean(abs(p - ref[i]) > 5), 1))
})))
