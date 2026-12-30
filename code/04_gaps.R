# Step 7: effect of each paper-vs-code gap on QRF. Same splits; one thing changes at a time.
source("code/common.R")
y <- d$P_retention
o <- data.table::fread("data/PRet_Original_data.csv", data.table = FALSE)
veg <- o[match(d$UID, o$UID), c("EVI_PCA", "NDVI_PCA")]
has_veg <- which(complete.cases(veg))
cat("Rows with NDVI and EVI:", length(has_veg), "of", nrow(d), "\n")
X26 <- setdiff(XV, "LandUse")            # LandUse is the only script predictor absent from Fig. 3
loc <- as.integer(factor(paste(d$Lat, d$Long)))
base <- function(tr, te, ...) qrf(d[tr, XV], y[tr], d[te, XV], ...)

# Which nodesize does quantregForest(ntree = 150) use? Same seed must give the same forest.
tr1 <- split_rows(1)
f <- function(...) { set.seed(1); quantregForest::quantregForest(d[tr1, XV], y[tr1], ntree = 30, ...)$forest$ndbigtree }
u <- f()
cat("Default equals nodesize 5:", identical(u, f(nodesize = 5)), "| equals nodesize 10:", identical(u, f(nodesize = 10)), "\n")
writeLines(c(paste("default_equals_nodesize5", identical(u, f(nodesize = 5)), sep = ","),
             paste("default_equals_nodesize10", identical(u, f(nodesize = 10)), sep = ",")), "results/runs/nodesize_check.csv")

run_all(list(
  "Script: 27 predictors, nodesize 5, median" = function(tr, te) base(tr, te),
  "nodesize 10" = function(tr, te) base(tr, te, nodesize = 10),
  "26 predictors (no LandUse), mtry 9" = function(tr, te) qrf(d[tr, X26], y[tr], d[te, X26], mtry = 9),
  "26 predictors (no LandUse), default mtry 8" = function(tr, te) qrf(d[tr, X26], y[tr], d[te, X26]),
  "Mean instead of median" = function(tr, te) base(tr, te, what = function(v) mean(v, na.rm = TRUE)),  # a few tree values are missing
  "Consistent category codes" = function(tr, te) qrf(dc[tr, XV], y[tr], dc[te, XV]),
  "Rows with NDVI/EVI, without them" = function(tr, te) {
    tr <- intersect(tr, has_veg); te <- intersect(te, has_veg); list(pred = base(tr, te), test = te) },
  "Rows with NDVI/EVI, with them" = function(tr, te) {
    tr <- intersect(tr, has_veg); te <- intersect(te, has_veg); x <- cbind(d[XV], veg)
    list(pred = qrf(x[tr, ], y[tr], x[te, ]), test = te) },
  "Test rows at new locations only" = function(tr, te) {
    te <- te[!loc[te] %in% loc[tr]]; list(pred = base(tr, te), test = te) }
), "results/runs/gaps.csv")
