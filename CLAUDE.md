# Project brief

Reproduce McDowell et al. (2026), "A global dataset and map of soil phosphorus retention/sorption for assessing phosphorus use efficiency and loss to water", Scientific Data 13, 1289, doi:10.1038/s41597-026-07410-0. Course: AI4EO (GeoAI), M2 Data Science, Lebanese University. Due 12 Jan 2027. Goal: rerun the authors' code and compare our numbers with the paper. No new method.

Paper targets: QRF test R2 0.67, RMSE 13.9, MAE 8.8. Gradient boosting R2 0.67, RMSE 15.3, MAE 10.6. Top-5-predictor experiment: R2 0.62 vs 0.68 with all predictors. 5,730 observations, 26 predictors (paper).

## Rules
- Note from the original brief: the course forbids AI-written report text and the doctor asked for no contribution. The user has decided to request a report, an extended presentation and new models anyway (see "Extra deliverables"). Keep all numbers in the report and slides traceable to files in results/.
- Never edit files in `original_code/`; work on copies.
- Commit after each step with a clear message.
- Runnable on a normal laptop, CPU only.
- Environment: this repo runs in a GitHub Codespace (rocker R 4.4 image, see `.devcontainer/`). Use renv and record package versions.

## Inputs (Figshare item 28612607, API: https://api.figshare.com/v2/articles/28612607)
| File | Size | Use |
|---|---|---|
| PRet_For_Paper.R | 10 KB | original script -> `original_code/` |
| Pretention_data_Residuals.csv | 1.7 MB | output of the script's full-data fit; contains all 27 predictors + P_retention + CONTINENT + Lat/Long -> main modelling input, `data/` |
| Final_Data_Fits.xlsx | 18 MB | cross-check, `data/` |
| Global10k2_P_Retention_Predictions_QGIS.zip | 111 MB | optional step 8 only |
| 20th/50th/80th PRet zips | ~4.4 GB | do NOT download |

## Steps
1. renv setup, record package versions.
2. Run original script as-is; log every error and change in CHANGES.md.
3. 70/30 split stratified by CONTINENT (rsample::initial_split), QRF ntree 150, mtry 9, nodesize 5. Test R2, RMSE, MAE.
4. Seeds 1..10: mean and SD of each metric.
5. CART, MARS, GBM, RF with defaults on the same splits -> same table as paper Table 4.
6. Importance ranking (paper Fig. 3) and top-5-predictor experiment.
7. Paper vs code gaps: 26 vs 27 predictors; NDVI/EVI disabled; test their effect.
8. Optional: Q50 map for one region only.

Outputs: results/comparison_table.csv + figure (paper vs ours), results/importance.png, README.md (one-command run, environment, factual log of matches/mismatches).

## Extra deliverables (requested by the user; do these after steps 1-7 are done)
9. New models: after the reproduction, try additional models on the same 10 seeded splits and same metrics, e.g. ranger, XGBoost, LightGBM, Cubist, SVM (kernlab), and optionally spatially blocked CV by continent. Add them to results/comparison_table.csv in a separate "our extensions" section, clearly separated from the paper's models.
10. Presentation: the team's existing deck is in `presentation/` (uploaded by the user). Do not overwrite it. Make a copy `presentation/Soil_Phosphorus_Retention_Presentation_Extended.pptx` that keeps all existing slides and appends new slides, using the deck's own layouts/theme: reproduction setup, issues found (missing input files, no seed, 26 vs 27 predictors, NDVI/EVI, nodesize, R2 definition), paper vs ours table, seed variability, Table 4 comparison, importance ranking vs paper Fig. 3, top-5 experiment, new models and their results, conclusion. Use R `officer` (or python-pptx) and insert figures from results/.
11. Report: `report/Reproduction_Report.docx` covering the same content: introduction, data, methods, reproduction results vs paper, discrepancies, new models, limitations, references. Every number must come from results/.

## Findings already made from reading PRet_For_Paper.R (verify when running)
- Script reads `PRet_Original_data.csv` and `NewDataOct20/Global10k2Points.csv`; neither is published on Figshare. The script cannot run as-is. Workaround: use Pretention_data_Residuals.csv and skip the global-grid prediction block.
- No set.seed anywhere.
- rfVarsWanted has 27 predictors; paper says 26. EVI_PCAG84 / NDVI_PCAG84 are commented out.
- quantregForest called with only ntree=150 (no mtry, no nodesize). Default mtry = floor(27/3) = 9 matches the paper; check the default nodesize vs the paper's 5.
- Test predictions use the median (quantile 0.5), not the mean.
- "R2" is caret::postResample Rsquared = squared Pearson correlation, not 1-SSE/SST; script also prints Nash-Sutcliffe (= 1-SSE/SST). Report both.
- caret is used via caret:: but never loaded; VeryLargeIntegers is loaded but unused; ie2misc (vnse) may be archived on CRAN.
- initial_split(PRetentionV, CONTINENT, prop=0.7): CONTINENT binds to `strata` positionally, so the split is stratified.
- Paper PDF needed for Table 4 values, Fig. 3 ranking and hyperparameter text; put it in `paper/`.
