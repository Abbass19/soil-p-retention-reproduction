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
doc <- docx_set_paragraph_style(doc, "Titre1", "heading 1", fp_p = fp_par(padding.top = 14, padding.bottom = 6, keep_with_next = TRUE), fp_t = fp_text(font.family = "Cambria", font.size = 17, bold = TRUE, color = GREEN))
doc <- docx_set_paragraph_style(doc, "Titre2", "heading 2", fp_p = fp_par(padding.top = 8, padding.bottom = 4, keep_with_next = TRUE), fp_t = fp_text(font.family = "Cambria", font.size = 13, bold = TRUE, color = "#3F6B35"))
ctr <- function(t, s, b = FALSE, col = "black", top = 0) doc <<- body_add_fpar(doc, fpar(ftext(t, fp_text(font.family = if (b) "Cambria" else "Calibri", font.size = s, bold = b, color = col)), fp_p = fp_par(text.align = "center", padding.top = top, padding.bottom = 6)))

# ---- title page
ctr("AI4EO Course Project  |  GeoAI in Agriculture", 12, col = "#A9561E", top = 130)
ctr("Reproducing a global map model of soil phosphorus retention", 27, TRUE, GREEN, 16)
ctr("A rerun of the published code and data of McDowell et al. (2026), Scientific Data 13, 1289, with additional models", 13, top = 8)
ctr("Hazar Kais   |   Nada Al Jajieh   |   Abbas Zahereddine", 14, TRUE, top = 70)
ctr("Lebanese University, Master 2 Data Science", 12, top = 14); ctr("Supervised by Dr. Ghandour", 12); ctr("29 December 2026", 12)
doc <- body_add_break(doc)

R <- function(m, k, n) pm(tab[tab$model == m, ], k, n)
q <- tab[tab$model == QRF, ]; gp <- function(m, k, n = 2) sg(gap[gap$model == m, paste0("change_", k)], n)
CODE <- "Consistent category codes"; X26 <- "26 predictors (no LandUse), mtry 9"; VEG <- "Rows with NDVI/EVI, with them"
NEW <- tab[grepl("^B", tab$section), ]; best <- NEW$model[NEW$model != "QRF tuned"][1]   # sorted by RMSE
r2 <- "R\u00b2"; t4 <- rd("table4_consistency"); sd_of <- function(m) f(t4$implied_sd[t4$model == m], 1)

H1("Introduction")
P("Phosphorus (P) retention is the share of added phosphorus that a soil binds. It affects how much fertilizer a crop needs and how much phosphorus can reach rivers and lakes. McDowell et al. (2026) collected measurements from many countries, trained several machine learning models, and published global maps of topsoil P retention [1].")
P("This report checks how far the modelling part of that paper can be reproduced from the published files [2]. It has two parts. First, we rerun the authors' code and compare our test scores with the paper. Second, we train additional models on the same data splits to see whether any of them predicts better than the model the authors chose, Quantile Random Forest (QRF).")
P("The main findings are:")
BL(c(
  sprintf("QRF is reproduced: %s %s, RMSE %s and MAE %s over 10 random splits, against 0.67, 13.9 and 8.8 in the paper.", r2, R(QRF, "R2_cor", 3), R(QRF, "RMSE", 2), R(QRF, "MAE", 2)),
  "The scores of the other three models in Table 4 of the paper are not reproduced. Their settings are not published.",
  sprintf("The importance ranking and the top-5 experiment are reproduced, but the published ranking matches node purity, not the permutation measure named in the paper."),
  "The script codes text categories differently in training and test data. Fixing this improves QRF.",
  sprintf("The best new model by RMSE is %s: RMSE %s and MAE %s on the same splits.", best, R(best, "RMSE", 2), R(best, "MAE", 2))))

H1("Data")
P("The paper starts from about 48,000 records and keeps 6,478 after filtering: valid coordinates, retention of at least 1%, sampling after 1980 and depth up to 25 cm. Environmental predictors were available for 5,730 of them, and these are used for modelling [1]. The target is topsoil P retention in percent. The predictors describe soil, climate, terrain, land cover, geology and population.")
P("Table 1 lists the files. Two inputs that the script reads are not published. We rebuilt the first, PRet_Original_data.csv, from the sheet Original_Data of Final_Data_Fits.xlsx. It gives 5,730 complete rows, equal to the published residuals file on every column used. The second is the global prediction grid, so the maps are outside this report.")
TAB(data.frame(File = c("PRet_For_Paper.R", "Pretention_data_Residuals.csv", "Final_Data_Fits.xlsx", "PRet_Original_data.csv", "Global10k2Points.csv"),
  Content = c("Authors' R script (QRF only)", "Predictors, target and fitted values, 5,730 rows", "Source data and fits, many sheets", "Main input of the script", "Global grid for the maps"),
  Status = c("Published, used", "Published, used", "Published, used", "Not published, rebuilt", "Not published, maps not redone")),
  "Files used, and files the script needs but that are not published.", c(2.3, 2.6, 1.6), left = 3)
P("Two properties of the data matter for the evaluation. Of the 5,730 rows, 761 have the same coordinates as an earlier row, so a random split can place samples from one site in both training and test data. Also, a few rows have an empty category (for example 32 without an income class); the script keeps the empty text as its own category.")

H1("Methods")
H2("Splits and metrics")
P("Every model uses the same 10 random splits (seeds 1 to 10). Each split has 70% training and 30% test data and keeps the share of each continent, as in the script. We report the mean and standard deviation (SD) over the 10 splits.")
P(sprintf("%s is reported in two ways, because the script uses the squared correlation between observed and predicted values, while the usual definition is 1 \u2212 SSE/SST. The second also penalises bias. RMSE and MAE are in percentage points of P retention. The script's QRF predicts the median (quantile 0.5), not the mean.", r2))
H2("The paper's models")
P("QRF runs with the script's settings: 150 trees and otherwise package defaults, which are 9 variables tried per split and a minimum node size of 5. We confirmed the node size by growing the same forest with the default and with an explicit value of 5. The paper text itself gives no hyperparameters. The script does not contain the other models, so CART (rpart), MARS (earth), gradient boosted trees (gbm) and random forest (randomForest) use package defaults. We also ran larger settings for the first three as a guess at what the authors may have used.")
H2("New models")
P("We added a tuned QRF, a random forest from the ranger package, XGBoost, LightGBM, Cubist and a support vector machine (SVM) with a radial kernel. Table 2 shows what was tuned. Tuning used 5-fold cross-validation inside the training part of each split, and the test part was used only once, for the final score.")
TAB(data.frame(Model = c("QRF tuned", "Random forest (ranger)", "XGBoost", "LightGBM", "Cubist", "SVM (RBF kernel)"),
  Tuned = c("mtry 3, 5, 9; node size 2, 5", "mtry 6, 9, 14; node size 2, 5", "depth 6, 8, 10; number of rounds", "leaves 31, 63, 127; number of rounds", "neighbors 0, 5", "C 2, 8; sigma 0.015, 0.04"),
  Fixed = c("150 trees, consistent category codes", "500 trees", "learning rate 0.05, row share 0.8, column share 0.6", "learning rate 0.05, row share 0.8, column share 0.6", "20 committees", "scaled inputs")),
  "Settings of the new models. Tuning grids were searched by 5-fold cross-validation in the training data.", c(1.7, 2.4, 2.4), left = 3)
H2("Leave-one-continent-out test")
P(sprintf("Random splits test on places close to the training sites. As a harder test, we trained QRF and %s on six continents and predicted the seventh, for each continent in turn.", best))

H1("Reproduction results")
H2("Comparison with Table 4 of the paper")
ord <- c("CART", "MARS", "Gradient boosted trees", QRF, "QRF (nodesize 10)", "Random forest", "CART (cp 0.001)", "MARS (degree 2)", "Gradient boosted trees (500 trees, depth 6)")
z <- tab[match(ord, tab$model), ]; na0 <- function(x, n) ifelse(is.na(x), "\u2013", f(x, n))
P(sprintf("QRF agrees with the paper on all three metrics (Table 3, Figure 1). The paper's values are within one SD of our means. The other three models have a lower %s than in the paper when run with default settings. Larger settings bring CART to %s and boosted trees to %s in %s, close to the paper, but their RMSE is then lower than the published one.", r2, g(tab, "CART (cp 0.001)", "R2_cor_mean", 2), g(tab, "Gradient boosted trees (500 trees, depth 6)", "R2_cor_mean", 2), r2))
TAB(data.frame(Model = sub("Gradient boosted trees", "Boosted trees", ord), a = na0(z$paper_R2, 2), b = pm(z, "R2_cor", 3), b2 = f(z$R2_sse_mean, 3), c = na0(z$paper_RMSE, 1), d = pm(z, "RMSE", 2), e = na0(z$paper_MAE, 1), f = pm(z, "MAE", 2)) |>
  setNames(c("Model", paste(r2, "paper"), paste(r2, "ours"), paste(r2, "ours, 1\u2212SSE/SST"), "RMSE paper", "RMSE ours", "MAE paper", "MAE ours")),
  "Paper values (test set) and our mean \u00b1 SD over 10 splits. The last three rows use larger settings that we chose.", c(1.55, .55, 1.0, .85, .55, .9, .5, .85), size = 8.5, hl = 4)
FIG("comparison_figure.png", "Paper values and our mean \u00b1 SD for the four models in Table 4 of the paper.", 6.4, 2.5)
P(sprintf("Table 4 of the paper also has an internal inconsistency. %s and RMSE together imply the spread of the test values, RMSE / \u221a(1 \u2212 %s). This gives an SD of %s for CART, %s for MARS and %s for boosted trees, but %s for QRF. The SD in our test sets is %s. One explanation is that the first three models were tested on different data from QRF. The paper does not say, so this remains open.", r2, r2, sd_of("CART"), sd_of("MARS"), sd_of("Gradient boosted trees"), sd_of(QRF), sd_of("Our test sets (mean SD, 10 seeds)")))
H2("Variation between splits")
mm <- function(k, n) paste(f(sm$min[sm$metric == k], n), "to", f(sm$max[sm$metric == k], n))
P(sprintf("The script sets no random seed, so the published split cannot be recovered. Over our 10 splits, QRF %s ranges from %s, RMSE from %s and MAE from %s (Figure 2). The published values fall inside all three ranges. Differences between models that are smaller than this spread are only meaningful when both models use the same splits.", r2, mm("R2_cor", 3), mm("RMSE", 2), mm("MAE", 2)))
FIG("seed_variability.png", "QRF test scores for each seed. Solid line: our mean. Dashed line: paper.", 6.4, 2.43)
H2("Predictor importance")
P(sprintf("Fig. 3 of the paper ranks 26 predictors. Our ranking by node purity has a rank correlation of %s with it and the same five leading predictors (Figure 3). The paper states that it used permutation importance. That measure gives a rank correlation of only %s and shares %d of the top five. The published figure therefore appears to show node purity, which is what the script's plotting call returns by default.", f(agr$spearman_with_fig3[2], 2), f(agr$spearman_with_fig3[1], 2), agr$shared_top5[1]))
FIG("importance.png", "Relative importance in Fig. 3 of the paper (read from the figure) and in our full-data fit, by node purity and by permutation.", 6.3, 4.84)
H2("Top-5-predictor experiment")
P(sprintf("The five leading predictors are runoff, water holding capacity, bulk density, precipitation and soil organic carbon. With these alone, %s falls from %s to %s. The paper reports 0.68 and 0.62 (its Table 4 gives 0.67 for the full model). The size of the drop is the same.", r2, pm(top[1, ], "R2_cor", 3), pm(top[2, ], "R2_cor", 3)))

H1("Discrepancies in the published code")
P("Table 4 shows how much each difference between the paper and the script matters. Each row changes one thing and keeps the same 10 splits.")
G <- c("As in the script" = gap$reference[1], "Node size 10" = "nodesize 10", "26 predictors (no land use)" = X26, "26 predictors, its default mtry 8" = "26 predictors (no LandUse), default mtry 8", "Mean instead of median" = "Mean instead of median",
  "Same category codes" = CODE, "NDVI/EVI rows, without them" = "Rows with NDVI/EVI, without them", "NDVI/EVI rows, with them" = VEG, "Test rows at new locations only" = "Test rows at new locations only")
z <- gap[match(G, gap$model), ]
ch <- function(k) ifelse(z$model == z$reference | grepl("without them", z$model), "\u2013", sg(z[[paste0("change_", k)]], 2))
TAB(data.frame(Version = names(G), a = f(z$R2_cor_mean, 3), b = f(z$RMSE_mean, 2), c = f(z$MAE_mean, 2), d = ch("RMSE"), e = ch("MAE")) |> setNames(c("QRF version", r2, "RMSE", "MAE", "Change in RMSE", "Change in MAE")),
  "Effect of each gap on QRF, mean over 10 splits. NDVI/EVI are compared on the rows where both are available.", c(2.4, .7, .8, .8, 1, 1), hl = 6)
BL(c("Missing input files: neither input file of the script is published. One could be rebuilt.",
  "No seed: results change with every run.",
  "Number of predictors: the script has 27, the paper 26. The extra one is land use, the only script predictor missing from Fig. 3 of the paper. It has almost no effect. With 26 predictors the default mtry would be 8, not 9.",
  "NDVI and EVI: listed in the paper but switched off in the script. They are in the Excel file, and adding them does not improve the model.",
  sprintf("Category codes: soil group, parent material, income class, biome and land use are passed as text. The software turns them into numbers separately for training and test data, so a category can get a different number in each. Using the same numbers changes RMSE by %s and lowers it on %d of 10 splits. The script also predicts the map one continent at a time, so the published maps may be affected. We could not check this without the grid.", gp(CODE, "RMSE"), gap$seeds_lower_RMSE[gap$model == CODE]),
  sprintf("Repeated sites: on test samples from locations that do not occur in training, RMSE is %s instead of %s. The random split is therefore somewhat optimistic.", g(gap, "Test rows at new locations only", "RMSE_mean", 2), g(tab, QRF, "RMSE_mean", 2))), lead = TRUE)

H1("New models")
vb <- function(ref, col) vs[vs$reference == ref & vs$model == best, col]
a <- lo[lo$model == "QRF" & lo$continent == "All (pooled)", ]; b <- lo[lo$model == best & lo$continent == "All (pooled)", ]
# the wording below is only true if these hold
stopifnot(best == "XGBoost", vb("QRF script settings", "seeds_better_RMSE") == 10, vb("QRF consistent codes", "seeds_better_RMSE") == 10,
  vb("QRF script settings", "d_MAE") > 0, vb("QRF consistent codes", "d_MAE") > 0, a$RMSE < b$RMSE, abs(vs$d_RMSE[vs$model == "QRF tuned" & vs$reference == "QRF consistent codes"]) < 0.05)
P(sprintf("%s has the lowest RMSE of all models (Table 5, Figure 4). It beats the script's QRF on all 10 splits, by %s percentage points on average. Part of this comes from the category codes: against QRF with the same codes in training and test data the difference is %s, still on all 10 splits. LightGBM is almost as good.",
  best, f(-vb("QRF script settings", "d_RMSE"), 2), f(-vb("QRF consistent codes", "d_RMSE"), 2)))
P(sprintf("For MAE the order is reversed. QRF with the same codes has an MAE of %s, against %s for %s, and is better on all 10 splits. QRF predicts the median, which suits MAE, while most of the other models are trained to minimise squared error. No new model is therefore better than QRF on every metric. Tuning QRF gives no gain over the default settings once the category codes are fixed.", g(gap, CODE, "MAE_mean", 2), g(tab, best, "MAE_mean", 2), best))
z <- NEW; w <- vs[vs$reference == "QRF script settings", ]; w <- w[match(z$model, w$model), ]
TAB(rbind(data.frame(a = "QRF, script settings", b = pm(q, "R2_cor", 3), b2 = f(q$R2_sse_mean, 3), c = pm(q, "RMSE", 2), d = pm(q, "MAE", 2), e = "\u2013", f = "\u2013"),
  data.frame(a = "QRF, same category codes", b = pm(gap[gap$model == CODE, ], "R2_cor", 3), b2 = g(gap, CODE, "R2_sse_mean", 3), c = pm(gap[gap$model == CODE, ], "RMSE", 2), d = pm(gap[gap$model == CODE, ], "MAE", 2), e = as.character(gap$seeds_lower_RMSE[gap$model == CODE]), f = "\u2013"),
  data.frame(a = z$model, b = pm(z, "R2_cor", 3), b2 = f(z$R2_sse_mean, 3), c = pm(z, "RMSE", 2), d = pm(z, "MAE", 2), e = as.character(w$seeds_better_RMSE), f = as.character(w$seeds_better_MAE))) |>
  setNames(c("Model", r2, "1\u2212SSE/SST", "RMSE", "MAE", "Splits with lower RMSE", "Splits with lower MAE")),
  "New models and QRF on the same 10 splits (mean \u00b1 SD). The last two columns count splits, out of 10, on which the model beats the script's QRF.", c(1.75, 1.0, .8, .95, .85, .75, .7), size = 9, hl = 2 + which(z$model == best))
FIG("all_models_figure.png", "All models on the same 10 splits. Dashed line: QRF with the script's settings.", 6.3, 3.55)
doc <- body_add_break(doc)
H2("Leave-one-continent-out test")
P(sprintf("Accuracy drops sharply when a whole continent is missing from training (Table 6, Figure 5). Over all left-out samples, QRF has an %s of %s and an RMSE of %s, against %s and %s on the random splits. %s loses its advantage: its RMSE is %s. Oceania, the continent with the fewest samples, is the hardest to predict. Scores from random splits therefore describe accuracy near existing samples, not in regions without samples.",
  r2, f(a$R2_cor, 2), f(a$RMSE, 1), g(gap, CODE, "R2_cor_mean", 2), g(gap, CODE, "RMSE_mean", 1), best, f(b$RMSE, 1)))
co <- unique(lo$continent[order(-lo$n * (lo$continent != "All (pooled)"))]); a <- lo[lo$model == "QRF", ]; b <- lo[lo$model == best, ]
a <- a[match(co, a$continent), ]; b <- b[match(co, b$continent), ]; sh <- sub("Random forest \\(ranger\\)", "RF", best)
TAB(data.frame(co, format(a$n, big.mark = ","), f(a$R2_cor, 2), f(a$RMSE, 1), f(a$MAE, 1), f(b$R2_cor, 2), f(b$RMSE, 1), f(b$MAE, 1)) |>
  setNames(c("Left-out continent", "Samples", paste("QRF", r2), "QRF RMSE", "QRF MAE", paste(sh, r2), paste(sh, "RMSE"), paste(sh, "MAE"))),
  "Scores on each continent when it is left out of training. QRF uses the same category codes in training and test data.", c(1.5, .75, .7, .75, .7, .8, .85, .75), hl = length(co))
FIG("leave_one_continent_out.png", "RMSE on each left-out continent.", 4.6, 3.11)

H1("Limitations")
BL(c("The global maps and the 20th and 80th percentile predictions were not checked, because the prediction grid is not published.",
  "The settings of CART, MARS and boosted trees are not known. Our values for them show what the default settings give, not what the authors ran.",
  "The input data were taken as published. We did not check the filtering or the conversion of other sorption tests, which the paper used for about 43% of the observations.",
  "Fig. 3 values were read from the image, so they are approximate. The ranks are exact.",
  "The 10 test sets overlap, so the SD over seeds describes the effect of the split and is not a formal confidence interval.",
  "Tuning grids were small to keep the run time short. The leave-one-continent-out test was run once per continent."))

H1("Conclusion")
P(sprintf("The central modelling result of McDowell et al. (2026) can be reproduced from the published data. QRF reaches the published scores, the same five predictors lead, and the top-5 experiment gives the same loss in %s. The scores of the other three models are not reproduced, and without their settings the reason cannot be found.", r2))
P(sprintf("Most differences between the paper and the script have little effect. The exception is the coding of text categories, which should be fixed before the script is reused. %s gives a lower RMSE than QRF on random splits, but not a lower MAE, and the gain does not carry over to unseen continents. QRF also provides quantiles, which the paper needs for its uncertainty maps, so it remains a reasonable choice. The published maps should be read with care in regions with few samples.", best))

H1("References", num = FALSE)
RF <- c("[1] R. W. McDowell, C. Doscher, A. Noble, L. Burkitt, P. S. Pavinato, \u201cA global dataset and map of soil phosphorus retention/sorption for assessing phosphorus use efficiency and loss to water,\u201d Scientific Data, vol. 13, article 1289, 2026. doi:10.1038/s41597-026-07410-0.",
  "[2] R. W. McDowell et al., Data for \u201cA global dataset and map of soil phosphorus retention/sorption\u201d, Figshare, item 28612607, version 1. doi:10.6084/m9.figshare.28612607.v1.",
  "[3] R Core Team, R: A Language and Environment for Statistical Computing. The software versions are listed in Table A1.")
for (r in RF) P(r)
doc <- body_add_break(doc)
H1("Appendix: software versions", num = FALSE)
use <- c(R = "Language", quantregForest = "QRF", randomForest = "Random forest", rpart = "CART", earth = "MARS", gbm = "Boosted trees", ranger = "Random forest (new)", xgboost = "XGBoost", lightgbm = "LightGBM",
  Cubist = "Cubist", kernlab = "SVM", rsample = "Data splits", caret = "Metrics in the script", Metrics = "Metrics in the script", ie2misc = "Metrics in the script", data.table = "File reading", readxl = "File reading", ggplot2 = "Figures", officer = "Report", flextable = "Report tables")
.n$t <- .n$t - 1; T0 <- CAP; CAP <- function(kind, t, keep) T0(sub("Table [0-9]+", "Table A1", kind), t, keep)
TAB(data.frame(Package = names(use), Version = ver$version[match(names(use), ver$package)], Use = unname(use)), "Main packages and versions. The full list is in renv.lock.", c(1.8, 1.3, 2.6), left = 3, size = 9)

doc <- body_set_default_section(doc, prop_section(page_size = page_size(width = 8.27, height = 11.69), page_margins = page_mar(1, 1, .9, .9, .5, .5),
  footer_default = block_list(fpar(run_word_field("PAGE", prop = sz(9)), fp_p = fp_par(text.align = "center"))),
  footer_first = block_list(fpar(ftext("", sz(9))))))
doc <- set_doc_properties(doc, title = "Reproducing a global map model of soil phosphorus retention", creator = "Hazar Kais, Nada Al Jajieh, Abbas Zahereddine")
# state the line rule explicitly, otherwise LibreOffice clips figures and large text
sp <- xml2::xml_find_all(docx_body_xml(doc), "//w:spacing[@w:line and not(@w:lineRule)]")
xml2::xml_set_attr(sp, "w:lineRule", "auto")
print(doc, target = "report/Reproduction_Report.docx")
# R sets LD_LIBRARY_PATH, which stops LibreOffice from starting
rc <- system("env -u LD_LIBRARY_PATH soffice --headless --convert-to pdf --outdir report report/Reproduction_Report.docx")
if (rc != 0 || !file.exists("report/Reproduction_Report.pdf")) stop("PDF export failed")
cat("report written\n")
