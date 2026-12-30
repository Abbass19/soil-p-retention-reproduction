# Shared data, splits, metrics and runner. Every script runs from the project root.
suppressMessages({library(rsample); library(parallel)})
SEEDS <- 1:10
CORES <- min(2L, detectCores())
dir.create("results/runs", showWarnings = FALSE, recursive = TRUE)

d <- data.table::fread("data/Pretention_data_Residuals.csv", data.table = FALSE)
XV <- setdiff(names(d), c("P_retention", "predictedPRet", "residualsPRet", "UID", "Lat", "Long", "CONTINENT"))
TXT <- XV[sapply(d[XV], is.character)]
stopifnot(length(XV) == 27, nrow(d) == 5730)

# df: same data with text predictors as real factors (one shared set of levels)
df <- d
df[TXT] <- lapply(df[TXT], function(v) factor(ifelse(v == "", "missing", v)))
# dc: same data with text predictors as integer codes, identical in training and test
dc <- d
dc[TXT] <- lapply(dc[TXT], function(v) as.integer(factor(v)))

split_rows <- function(seed) {            # training row numbers of the shared split
  set.seed(seed)
  initial_split(d, prop = 0.7, strata = CONTINENT)$in_id
}
metrics <- function(obs, pred) data.frame(
  R2_cor = cor(obs, pred)^2, R2_sse = 1 - sum((obs - pred)^2) / sum((obs - mean(obs))^2),
  RMSE = sqrt(mean((obs - pred)^2)), MAE = mean(abs(obs - pred)))

# Run named functions f(train_rows, test_rows) -> predictions, for every seed; one CSV per script
run_all <- function(models, file, seeds = SEEDS) {
  jobs <- expand.grid(model = names(models), seed = seeds, stringsAsFactors = FALSE)
  # finished fits are kept in .cache/, so an interrupted run resumes; ./run_all.sh without arguments clears it
  dir.create(".cache", showWarnings = FALSE)
  out <- mclapply(seq_len(nrow(jobs)), function(i) {
    cf <- file.path(".cache", paste0(gsub("[^A-Za-z0-9]+", "_", paste(basename(file), jobs$model[i], jobs$seed[i])), ".rds"))
    if (file.exists(cf)) return(readRDS(cf))
    s <- jobs$seed[i]; tr <- split_rows(s); te <- setdiff(seq_len(nrow(d)), tr)
    set.seed(s)
    t0 <- proc.time()[[3]]; r <- models[[jobs$model[i]]](tr, te)
    if (!is.list(r)) r <- list(pred = r)
    if (!is.null(r$test)) te <- r$test
    r <- cbind(model = jobs$model[i], seed = s, n_test = length(te), metrics(d$P_retention[te], as.vector(r$pred)),
          params = if (is.null(r$params)) "" else r$params, seconds = round(proc.time()[[3]] - t0, 1))
    saveRDS(r, paste0(cf, ".tmp")); file.rename(paste0(cf, ".tmp"), cf); r
  }, mc.cores = CORES, mc.preschedule = FALSE)
  bad <- vapply(out, inherits, TRUE, "try-error"); if (any(bad)) stop(out[[which(bad)[1]]])
  out <- do.call(rbind, out)
  write.csv(out, file, row.names = FALSE)
  a <- aggregate(cbind(R2_cor, R2_sse, RMSE, MAE, seconds) ~ model, out, mean); a[-1] <- round(a[-1], 3)
  print(a[match(names(models), a$model), ], row.names = FALSE); invisible(out)
}
qrf <- function(x, y, xt, what = 0.5, ntree = 150, ...)
  predict(quantregForest::quantregForest(x, y, ntree = ntree, ...), xt, what = what)
