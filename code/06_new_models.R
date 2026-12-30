# Part 2 (our extensions): new models on the same 10 splits.
# Tuning: 5-fold CV inside the training rows only, lowest CV RMSE wins. Categories: factors
# (ranger, Cubist), one-hot columns (XGBoost, LightGBM, SVM), consistent codes (tuned QRF).
source("code/common.R")
y <- d$P_retention
X1 <- model.matrix(~ . - 1, df[XV]); colnames(X1) <- make.names(colnames(X1), unique = TRUE)
folds_of <- function(n) sample(rep(1:5, length.out = n))
rmse <- function(o, p) sqrt(mean((o - p)^2))
txt <- function(g) paste(names(g), unlist(g), sep = "=", collapse = " ")
# grid search: fit(train_rows, new_rows, params) -> predictions
grid_cv <- function(tr, grid, fit) {
  f <- folds_of(length(tr))
  e <- sapply(seq_len(nrow(grid)), function(j) mean(sapply(1:5, function(k)
    rmse(y[tr[f == k]], fit(tr[f != k], tr[f == k], grid[j, , drop = FALSE])))))
  as.list(grid[which.min(e), , drop = FALSE])
}
tuned <- function(grid, fit, final = fit) function(tr, te) {
  g <- grid_cv(tr, grid, fit); list(pred = final(tr, te, g), params = txt(g)) }

fit_qrf <- function(nt) function(tr, te, g) qrf(dc[tr, XV], y[tr], dc[te, XV], ntree = nt, mtry = g$mtry, nodesize = g$nodesize)
fit_ranger <- function(nt) function(tr, te, g) predict(ranger::ranger(x = df[tr, XV], y = y[tr], num.trees = nt, mtry = g$mtry,
  min.node.size = g$nodesize, num.threads = 1, seed = 1), df[te, XV], num.threads = 1)$predictions
fit_svm <- function(tr, te, g) {
  k <- apply(X1[tr, ], 2, sd) > 0
  as.vector(kernlab::predict(kernlab::ksvm(X1[tr, k], y[tr], kernel = "rbfdot", C = g$C, kpar = list(sigma = g$sigma)), X1[te, k])) }
fit_cubist <- function(tr, te, g) predict(Cubist::cubist(df[tr, XV], y[tr], committees = g$committees), df[te, XV], neighbors = g$neighbors)

# boosting: number of rounds chosen by early stopping on the same inner folds
fit_xgb <- function(tr, te) {
  D <- xgboost::xgb.DMatrix(X1[tr, ], label = y[tr], nthread = 1); f <- folds_of(length(tr)); best <- list(score = Inf)
  for (depth in c(6, 8, 10)) {
    pr <- xgboost::xgb.params(objective = "reg:squarederror", eta = 0.05, max_depth = depth, min_child_weight = 3,
                              subsample = 0.8, colsample_bytree = 0.6, nthread = 1, seed = 1)
    ev <- as.data.frame(xgboost::xgb.cv(pr, D, nrounds = 800, folds = split(seq_along(tr), f),
                                        early_stopping_rounds = 30, verbose = 0)$evaluation_log)
    if (min(ev$test_rmse_mean) < best$score) best <- list(score = min(ev$test_rmse_mean), pr = pr, n = which.min(ev$test_rmse_mean), depth = depth)
  }
  list(pred = predict(xgboost::xgb.train(best$pr, D, nrounds = best$n), X1[te, ]),
       params = sprintf("max_depth=%d nrounds=%d", best$depth, best$n))
}
fit_lgb <- function(tr, te) {
  f <- folds_of(length(tr)); best <- list(score = Inf)
  ds <- function() lightgbm::lgb.Dataset(X1[tr, ], label = y[tr], params = list(verbose = -1, num_threads = 1))
  for (leaves in c(31, 63, 127)) {
    pr <- list(objective = "regression", metric = "rmse", learning_rate = 0.05, num_leaves = leaves, min_data_in_leaf = 10,
               feature_fraction = 0.6, bagging_fraction = 0.8, bagging_freq = 1, num_threads = 1, verbose = -1, seed = 1, deterministic = TRUE)
    cv <- lightgbm::lgb.cv(pr, ds(), nrounds = 800, folds = split(seq_along(tr), f), early_stopping_rounds = 30, verbose = -1)
    if (cv$best_score < best$score) best <- list(score = cv$best_score, pr = pr, n = cv$best_iter, leaves = leaves)
  }
  list(pred = predict(lightgbm::lgb.train(best$pr, ds(), nrounds = best$n), X1[te, ]),
       params = sprintf("num_leaves=%d nrounds=%d", best$leaves, best$n))
}
NEW <- list(
  "QRF tuned" = tuned(expand.grid(mtry = c(3, 5, 9), nodesize = c(2, 5)), fit_qrf(30), fit_qrf(150)),
  "Random forest (ranger)" = tuned(expand.grid(mtry = c(6, 9, 14), nodesize = c(2, 5)), fit_ranger(100), fit_ranger(500)),
  "XGBoost" = fit_xgb, "LightGBM" = fit_lgb,
  "Cubist" = tuned(expand.grid(committees = 20, neighbors = c(0, 5)), fit_cubist),
  "SVM (RBF kernel)" = tuned(expand.grid(C = c(2, 8), sigma = c(0.015, 0.04)), fit_svm))
if (!exists("LIB_ONLY")) run_all(NEW, "results/runs/new_models.csv")
