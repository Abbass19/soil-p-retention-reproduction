# Part 2, optional: train on six continents, test on the seventh. QRF (consistent codes, script
# settings) and the best new model by mean RMSE over the 10 seeds, tuned inside each training part.
LIB_ONLY <- TRUE; source("code/06_new_models.R")
r <- read.csv("results/runs/new_models.csv")
r <- r[r$model != "QRF tuned", ]; a <- tapply(r$RMSE, r$model, mean); best <- names(which.min(a))
cat("Best new model by mean RMSE:", best, "\n")
fits <- setNames(list(function(tr, te) qrf(dc[tr, XV], y[tr], dc[te, XV]), NEW[[best]]), c("QRF", best))
jobs <- expand.grid(model = names(fits), continent = names(sort(-table(d$CONTINENT))), stringsAsFactors = FALSE)
res <- mclapply(seq_len(nrow(jobs)), function(i) {
  cf <- file.path(".cache", paste0(gsub("[^A-Za-z0-9]+", "_", paste("loco", jobs$model[i], jobs$continent[i])), ".rds"))
  if (file.exists(cf)) return(readRDS(cf))
  te <- which(d$CONTINENT == jobs$continent[i]); tr <- setdiff(seq_len(nrow(d)), te)
  set.seed(1); p <- fits[[jobs$model[i]]](tr, te); if (is.list(p)) p <- p$pred
  r <- data.frame(row = te, model = jobs$model[i], continent = jobs$continent[i], obs = y[te], pred = as.vector(p))
  saveRDS(r, paste0(cf, ".tmp")); file.rename(paste0(cf, ".tmp"), cf); r
}, mc.cores = CORES, mc.preschedule = FALSE)
if (any(b <- vapply(res, inherits, TRUE, "try-error"))) stop(res[[which(b)[1]]])
res <- do.call(rbind, res)
one <- function(x, who) cbind(model = x$model[1], continent = who, n = nrow(x), metrics(x$obs, x$pred))
out <- do.call(rbind, c(lapply(split(res, res$model), one, who = "All (pooled)"),
                        lapply(split(res, list(res$continent, res$model)), function(x) one(x, x$continent[1]))))
write.csv(out, "results/leave_one_continent_out.csv", row.names = FALSE); print(out, row.names = FALSE, digits = 3)
