# Collects results/runs/*.csv into the final tables and figures.
suppressMessages(library(ggplot2))
rd <- function(f) read.csv(file.path("results/runs", f))
M <- c("R2_cor", "R2_sse", "RMSE", "MAE")
summ <- function(r) do.call(rbind, lapply(unique(r$model), function(m) {
  x <- r[r$model == m, ]
  cbind(model = m, n_seeds = nrow(x), as.data.frame(as.list(unlist(lapply(M, function(k)
    setNames(c(mean(x[[k]]), sd(x[[k]])), paste0(k, c("_mean", "_sd"))))))))
}))
pm <- rd("paper_models.csv"); gp <- rd("gaps.csv"); nw <- rd("new_models.csv"); t5 <- rd("top5.csv")
stopifnot(all(table(pm$model) == 10), all(table(nw$model) == 10), all(table(gp$model) == 10), all(table(t5$model) == 10))
QRF <- "QRF (script settings)"
paper <- data.frame(model = c("CART", "MARS", "Gradient boosted trees", QRF),
                    paper_R2 = c(.54, .55, .67, .67), paper_RMSE = c(18.2, 18.0, 15.3, 13.9), paper_MAE = c(13.1, 13.4, 10.6, 8.8))
write.csv(paper, "results/paper_table4.csv", row.names = FALSE)

# ---- comparison table: two separate sections
s <- summ(pm); s <- s[match(c("CART", "MARS", "Gradient boosted trees", QRF, "Random forest",
  "CART (cp 0.001)", "MARS (degree 2)", "Gradient boosted trees (500 trees, depth 6)"), s$model), ]
s$section <- rep(c("A. Paper's models, package defaults", "A2. Paper's models, larger settings (our guess)"), c(5, 3))
g <- summ(gp); g10 <- g[g$model == "nodesize 10", ]; g10$model <- "QRF (nodesize 10)"; g10$section <- s$section[1]
n <- summ(nw); n$section <- "B. Our extensions (tuned by 5-fold CV in training)"; n <- n[order(n$RMSE_mean), ]
tab <- rbind(s[1:4, ], g10, s[5:8, ], n)
tab <- cbind(tab[c("section", "model")], paper[match(tab$model, paper$model), -1], tab[setdiff(names(tab), c("section", "model"))])
num <- sapply(tab, is.numeric); tab[num] <- lapply(tab[num], round, 4)
write.csv(tab, "results/comparison_table.csv", row.names = FALSE, na = "")
gg <- g; gg[-1] <- round(gg[-1], 4)
gg$n_test_mean <- round(sapply(gg$model, function(m) mean(gp$n_test[gp$model == m])))
# paired change against the right reference, same seeds
ref <- ifelse(gg$model == "Rows with NDVI/EVI, with them", "Rows with NDVI/EVI, without them", gg$model[1])
dif <- function(m, r, k) { a <- gp[gp$model == m, ]; b <- gp[gp$model == r, ]; a[[k]][order(a$seed)] - b[[k]][order(b$seed)] }
for (k in M) gg[[paste0("change_", k)]] <- round(mapply(function(m, r) mean(dif(m, r, k)), gg$model, ref), 4)
gg$seeds_lower_RMSE <- mapply(function(m, r) sum(dif(m, r, "RMSE") < 0), gg$model, ref)
gg$reference <- ref
write.csv(gg, "results/gap_effects.csv", row.names = FALSE)
tt <- summ(t5); tt[-1] <- round(tt[-1], 4); tt$paper_R2 <- c(.68, .62, NA, NA); write.csv(tt, "results/top5_experiment.csv", row.names = FALSE, na = "")

# ---- paired comparison of every new model with QRF: script version and consistent-code version
q1 <- pm[pm$model == QRF, ]; q2 <- gp[gp$model == "Consistent category codes", ]
pr <- do.call(rbind, lapply(n$model, function(m) do.call(rbind, lapply(list(script = q1, consistent = q2), function(q) {
  x <- nw[nw$model == m, ]; x <- x[order(x$seed), ]; q <- q[order(q$seed), ]
  data.frame(model = m, d_R2_cor = mean(x$R2_cor - q$R2_cor), d_RMSE = mean(x$RMSE - q$RMSE), seeds_better_RMSE = sum(x$RMSE < q$RMSE),
             d_MAE = mean(x$MAE - q$MAE), seeds_better_MAE = sum(x$MAE < q$MAE)) }))))
pr <- cbind(reference = rep(c("QRF script settings", "QRF consistent codes"), nrow(n)), pr)
pr[c("d_R2_cor", "d_RMSE", "d_MAE")] <- round(pr[c("d_R2_cor", "d_RMSE", "d_MAE")], 4)
write.csv(pr, "results/new_models_vs_qrf.csv", row.names = FALSE)
q <- q1[order(q1$seed), c("seed", M)]
write.csv(q, "results/qrf_by_seed.csv", row.names = FALSE)
rng <- do.call(rbind, lapply(M, function(k) data.frame(metric = k, mean = mean(q[[k]]), sd = sd(q[[k]]), min = min(q[[k]]), max = max(q[[k]]))))
write.csv(rng, "results/qrf_seed_summary.csv", row.names = FALSE)

# ---- figures: deck colours, paper = orange diamond, ours = teal circle
PAP <- "#A9561E"; OUR <- "#2F7476"; INK <- "#22301F"
FONT <- if (any(grepl("Carlito", system("fc-list", intern = TRUE)))) "Carlito" else "sans"
th <- theme_minimal(base_size = 15, base_family = FONT) + theme(
  text = element_text(colour = INK), axis.text = element_text(colour = INK), panel.grid.minor = element_blank(),
  panel.grid.major.y = element_blank(), panel.grid.major.x = element_line(colour = "#D5DECB", linewidth = .4),
  strip.text = element_text(face = "bold", size = 14), legend.position = "top", legend.title = element_blank(),
  plot.background = element_rect(fill = "white", colour = NA), panel.spacing.x = unit(20, "pt"))
save <- function(p, f, w, h) ggsave(file.path("results", f), p, width = w, height = h, dpi = 200)
lab <- c(R2_cor = "R\u00b2 (higher = better)", RMSE = "RMSE (lower = better)", MAE = "MAE (lower = better)")
long <- function(t) do.call(rbind, lapply(names(lab), function(k) data.frame(model = t$model, section = t$section, metric = factor(lab[k], lab),
  mean = t[[paste0(k, "_mean")]], sd = t[[paste0(k, "_sd")]], paper = t[[c(R2_cor = "paper_R2", RMSE = "paper_RMSE", MAE = "paper_MAE")[[k]]]])))
sc <- list(scale_colour_manual(values = c(Paper = PAP, "Ours (mean \u00b1 SD, 10 seeds)" = OUR)),
           scale_shape_manual(values = c(Paper = 18, "Ours (mean \u00b1 SD, 10 seeds)" = 16)))
OUR_L <- "Ours (mean \u00b1 SD, 10 seeds)"
short <- function(m) { m <- sub("QRF (script settings)", "QRF", m, fixed = TRUE); sub("Gradient boosted trees", "Boosted trees", m) }

a <- long(tab[tab$model %in% paper$model, ]); a$model <- factor(short(a$model), rev(short(paper$model)))
save(ggplot(a, aes(y = model)) + facet_wrap(~metric, scales = "free_x") +
  geom_segment(aes(x = mean, xend = paper, yend = model), colour = "#9DB68C", linewidth = .8) +
  geom_errorbar(aes(xmin = mean - sd, xmax = mean + sd, colour = OUR_L), width = .22, linewidth = .8, orientation = "y") +
  geom_point(aes(x = mean, colour = OUR_L, shape = OUR_L), size = 3.6) +
  geom_point(aes(x = paper, colour = "Paper", shape = "Paper"), size = 5) + sc + scale_x_continuous(breaks = scales::breaks_pretty(3)) + labs(x = NULL, y = NULL) + th, "comparison_figure.png", 8.4, 3.3)

b <- long(tab[!grepl("^A2", tab$section), ])
b$model <- short(b$model); o <- unique(b$model[order(-b$mean * (b$metric == lab["RMSE"]))]); 
o <- with(b[b$metric == lab["RMSE"], ], model[order(-mean)]); b$model <- factor(b$model, o)
b$grp <- factor(ifelse(grepl("^A", b$section), "Paper's\nmodels", "Our\nextensions"), c("Paper's\nmodels", "Our\nextensions"))
qv <- b[b$model == "QRF", c("metric", "mean")]
save(ggplot(b, aes(x = mean, y = model)) + facet_grid(grp ~ metric, scales = "free", space = "free_y", switch = "y") +
  geom_vline(data = qv, aes(xintercept = mean), linetype = "22", colour = "#6B4A32") +
  geom_errorbar(aes(xmin = mean - sd, xmax = mean + sd), width = .25, linewidth = .8, colour = OUR, orientation = "y") +
  geom_point(size = 3.4, colour = OUR) + scale_x_continuous(breaks = scales::breaks_pretty(3)) + labs(x = "Mean \u00b1 SD over 10 seeds. Dashed line: QRF with script settings.", y = NULL) + th +
  theme(strip.placement = "outside", strip.text = element_text(size = 12.5), strip.text.y.left = element_text(angle = 0)), "all_models_figure.png", 8.6, 4.85)

ql <- do.call(rbind, lapply(names(lab), function(k) data.frame(seed = q$seed, metric = factor(lab[k], lab), v = q[[k]])))
pv <- data.frame(metric = factor(lab, lab), v = c(.67, 13.9, 8.8)); mv <- aggregate(v ~ metric, ql, mean)
ql$x <- factor(ql$seed)
save(ggplot(ql, aes(x, v)) + facet_wrap(~metric, scales = "free_y") +
  geom_hline(data = mv, aes(yintercept = v, linetype = "Our mean"), colour = OUR, linewidth = .8) +
  geom_hline(data = pv, aes(yintercept = v, linetype = "Paper"), colour = PAP, linewidth = .8) +
  geom_point(size = 3.2, colour = OUR) + scale_linetype_manual(values = c("Our mean" = "solid", Paper = "22"),
    guide = guide_legend(override.aes = list(colour = c(OUR, PAP)))) + labs(x = "Seed", y = NULL) + th +
  theme(panel.grid.major.y = element_line(colour = "#D5DECB", linewidth = .4), panel.grid.major.x = element_blank()), "seed_variability.png", 8.6, 3.5)

im <- read.csv("results/importance.csv")
ord <- c(im$label[order(im$paper_rank)][seq_len(26)], im$label[is.na(im$paper_rank)])
W <- c("Paper, Fig. 3", "Ours, node purity", "Ours, permutation")
il <- rbind(data.frame(label = im$label, w = W[1], v = im$paper_relative, r = im$paper_rank),
            data.frame(label = im$label, w = W[2], v = im$IncNodePurity / max(im$IncNodePurity), r = im$rank_purity),
            data.frame(label = im$label, w = W[3], v = im$perm_IncMSE / max(im$perm_IncMSE), r = im$rank_perm))
il$label <- factor(il$label, rev(ord)); il$w <- factor(il$w, W); il$top <- !is.na(il$r) & il$r <= 5
save(ggplot(il, aes(v, label, fill = w == W[1], alpha = top)) + facet_wrap(~w) + geom_col(width = .72, na.rm = TRUE) +
  geom_text(aes(label = ifelse(is.na(r), "not listed", r), x = ifelse(is.na(v), 0, v)), hjust = -.25, size = 4.1, family = FONT, colour = INK, alpha = 1) +
  scale_fill_manual(values = c("TRUE" = PAP, "FALSE" = OUR), guide = "none") + scale_alpha_manual(values = c(.45, 1), guide = "none") +
  scale_x_continuous(limits = c(0, 1.2), breaks = c(0, .5, 1)) +
  labs(x = "Relative importance (highest = 1). Number = rank; dark bars = top 5.", y = NULL) + th, "importance.png", 8.9, 6.9)

gd <- gg[gg$model != gg$reference & !grepl("without them", gg$model), ]
gd$label <- c("nodesize 10" = "Node size 10 instead of 5", "26 predictors (no LandUse), mtry 9" = "26 predictors (Land use dropped)",
  "26 predictors (no LandUse), default mtry 8" = "26 predictors, mtry 8 (its default)", "Mean instead of median" = "Mean instead of median",
  "Consistent category codes" = "Same category codes in train and test", "Rows with NDVI/EVI, with them" = "NDVI and EVI added",
  "Test rows at new locations only" = "Test only at new locations")[gd$model]
gd$sdd <- mapply(function(m, r) sd(dif(m, r, "RMSE")), gd$model, gd$reference); gd$sdm <- mapply(function(m, r) sd(dif(m, r, "MAE")), gd$model, gd$reference)
gl <- rbind(data.frame(label = gd$label, m = "Change in RMSE", v = gd$change_RMSE, s = gd$sdd), data.frame(label = gd$label, m = "Change in MAE", v = gd$change_MAE, s = gd$sdm))
gl$m <- factor(gl$m, unique(gl$m)); gl$label <- factor(gl$label, gd$label[order(-gd$change_RMSE)])
save(ggplot(gl, aes(v, label)) + facet_wrap(~m) + geom_vline(xintercept = 0, colour = "#6B4A32") +
  geom_errorbar(aes(xmin = v - s, xmax = v + s), width = .25, colour = OUR, linewidth = .8, orientation = "y") + geom_point(size = 3.4, colour = OUR) +
  labs(x = "Change against the script's QRF, mean \u00b1 SD. Left = better.", y = NULL) + th, "gap_effects.png", 8.4, 3.7)

lo <- read.csv("results/leave_one_continent_out.csv"); lo <- lo[lo$continent != "All (pooled)", ]
lo$continent <- factor(lo$continent, unique(lo$continent[order(lo$n)]))
L <- unique(lo$model); lo$model <- factor(lo$model, L)
save(ggplot(lo, aes(RMSE, continent, colour = model, shape = model)) + geom_point(size = 4, position = position_dodge(width = .5)) +
  scale_colour_manual(values = setNames(c(PAP, OUR), L)) + scale_shape_manual(values = setNames(c(18, 16), L)) +
  scale_x_continuous(breaks = scales::breaks_pretty(6)) + labs(x = "RMSE on the left-out continent (percentage points)", y = NULL) + th, "leave_one_continent_out.png", 6.5, 4.4)
print(tab[c("model", "paper_R2", "R2_cor_mean", "R2_cor_sd", "R2_sse_mean", "RMSE_mean", "RMSE_sd", "MAE_mean", "MAE_sd")], row.names = FALSE, digits = 3)

l <- renv::lockfile_read()
pk <- sort(trimws(strsplit(read.dcf("DESCRIPTION")[, "Imports"], ",")[[1]]))
write.csv(data.frame(package = c("R", pk), version = c(l$R$Version, sapply(pk, function(p) l$Packages[[p]]$Version))),
          "results/software_versions.csv", row.names = FALSE)

# Table 4 check: R2 and RMSE of one row imply the SD of its test values
y <- read.csv("data/Pretention_data_Residuals.csv"); set.seed(1); library(rsample)
sds <- sapply(1:10, function(s) { set.seed(s); sd(testing(initial_split(y, prop = .7, strata = CONTINENT))$P_retention) })
write.csv(rbind(data.frame(model = paper$model, R2 = paper$paper_R2, RMSE = paper$paper_RMSE, implied_sd = round(paper$paper_RMSE / sqrt(1 - paper$paper_R2), 1)),
  data.frame(model = "Our test sets (mean SD, 10 seeds)", R2 = NA, RMSE = NA, implied_sd = round(mean(sds), 1))), "results/table4_consistency.csv", row.names = FALSE, na = "")
