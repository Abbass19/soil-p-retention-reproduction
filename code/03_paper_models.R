# Steps 3-5: the paper's models on 10 shared splits, package defaults unless stated.
source("code/common.R")
y <- d$P_retention
frm <- function(tr) cbind(df[tr, XV], y = y[tr])
run_all(list(
  "QRF (script settings)" = function(tr, te) qrf(d[tr, XV], y[tr], d[te, XV]),
  "Random forest" = function(tr, te) predict(randomForest::randomForest(df[tr, XV], y[tr]), df[te, XV]),
  "CART" = function(tr, te) predict(rpart::rpart(y ~ ., frm(tr)), df[te, XV]),
  "MARS" = function(tr, te) predict(earth::earth(y ~ ., frm(tr)), df[te, XV]),
  "Gradient boosted trees" = function(tr, te) {
    m <- gbm::gbm(y ~ ., data = frm(tr), distribution = "gaussian"); predict(m, df[te, XV], n.trees = m$n.trees) },
  # Our guesses at larger models: Table 4 may not come from default settings
  "CART (cp 0.001)" = function(tr, te) predict(rpart::rpart(y ~ ., frm(tr), cp = 0.001), df[te, XV]),
  "MARS (degree 2)" = function(tr, te) predict(earth::earth(y ~ ., frm(tr), degree = 2), df[te, XV]),
  "Gradient boosted trees (500 trees, depth 6)" = function(tr, te) predict(
    gbm::gbm(y ~ ., data = frm(tr), distribution = "gaussian", n.trees = 500, interaction.depth = 6), df[te, XV], n.trees = 500)
), "results/runs/paper_models.csv")
