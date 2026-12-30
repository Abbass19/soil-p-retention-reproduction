# Change and error log

Factual log of downloads, errors, changes and checks. `original_code/` is never edited.

## Step 1 - Inputs and environment (2026-12-30)

### Downloads
Source: Figshare item 28612607, version 1. Script: `code/01_download_data.R`. All MD5 sums match the Figshare API values.

| File | Bytes | MD5 |
|---|---|---|
| original_code/PRet_For_Paper.R | 10423 | e46692ef6202f2ea03f138bbf3a280d0 |
| data/Pretention_data_Residuals.csv | 1744642 | 7941ad4bfe503eda9194fc561c461f21 |
| data/Final_Data_Fits.xlsx | 18032730 | 2010a2fc4ed84ce90f2db8516a9a6887 |

- Data files are git-ignored and re-downloaded by the script. The API returns no licence value for the item.
- `original_code/` is excluded from line-ending conversion, so the committed script is byte-identical to Figshare.
- Not downloaded: the 20th/50th/80th percentile zips and the 10k2 predictions zip.

### Environment
- R 4.4.3, renv; all versions, including dependencies, are in `renv.lock`. Restore with `renv::restore()`.
- Direct dependencies are listed in `DESCRIPTION` (renv snapshot type "explicit").
- ie2misc is available on CRAN and installs (the brief expected it might be archived).

| Package | Version |
|---|---|
| caret | 7.1-0 |
| data.table | 1.18.6.1 |
| earth | 5.3.6 |
| gbm | 2.3.2 |
| ggplot2 | 4.0.5 |
| here | 1.0.2 |
| ie2misc | 0.9.2 |
| Metrics | 0.1.4 |
| quantregForest | 1.4-0 |
| randomForest | 4.7-1.2 |
| readxl | 1.6.0 |
| rpart | 4.1.27 |
| rsample | 1.3.2 |
| VeryLargeIntegers | 0.2.1 |

- `.devcontainer/setup.sh` changed to install from `renv.lock` (`renv::restore()`) instead of the newest CRAN versions. Restore tested in a clean clone with an empty cache: 100 packages, all direct dependencies load.

## Step 2 - Original script (2026-12-30)

### Runs of the unmodified script

| Run | Result | Log |
|---|---|---|
| 1 | Stops at line 6, `library(ie2misc)`: tcltk cannot load, `libtcl8.6.so` missing | `logs/02_as_is_run1.log` |
| 2 | After installing system packages libtcl8.6 and libtk8.6: stops at line 13, `PRet_Original_data.csv` does not exist | `logs/02_as_is_run2.log` |

libtcl8.6 and libtk8.6 were added to `.devcontainer/setup.sh`.

### Missing inputs
- `PRet_Original_data.csv`: rebuilt from sheet `Original_Data` of `Final_Data_Fits.xlsx` (`code/02a_rebuild_input.R`). 6,387 rows, 5,730 complete rows. The 32 columns used and the row order equal `Pretention_data_Residuals.csv`.
- The rebuilt file also has `EVI_PCA` and `NDVI_PCA` (22 and 26 missing values in the 5,730 rows), usable in step 7. The script's commented-out names are `EVI_PCAG84` and `NDVI_PCAG84`.
- `NewDataOct20/Global10k2Points.csv`: not in the downloaded files. The blocks that use it are skipped.

### Changes in the adapted copy
File: `code/02b_PRet_For_Paper_adapted.R`. Diff: `logs/02_adapted.diff`.

| Original line | Change |
|---|---|
| after 10 | added `set.seed(1)` and a PDF device for plots |
| 12 | input path -> `data/` |
| 18-35 | removed (reads the global grid) |
| 83 | output path -> `results/step2/` |
| 85-140 | removed (global grid predictions) |

### Result of the adapted copy (seed 1, one split)
Log: `logs/02_adapted_run.log`. Plots: `results/step2/plots.pdf`.

| Metric | Ours, test | Paper, test |
|---|---|---|
| R2 (squared correlation) | 0.674 | 0.67 |
| Nash-Sutcliffe | 0.661 | - |
| RMSE | 14.36 | 13.9 |
| MAE | 8.73 | 8.8 |

| Metric | Ours, full-data fit | Published CSV, full-data fit |
|---|---|---|
| R2 (squared correlation) | 0.942 | 0.942 |
| Nash-Sutcliffe | 0.934 | 0.935 |
| MSE | 37.77 | 37.48 |
| MAE | 3.88 | 3.87 |

The full-data values are computed on the training rows. Out-of-bag variance explained: 70.7%.

### Checks of the notes in the brief
- `mtry`: 9 used (printed by the model). `nodesize`: the randomForest regression default is 5. Both equal the paper values.
- Predictors in the code: 27.
- `library(ie2misc)` masks `mae` from Metrics; `vnse` gives the same value as the script's own Nash-Sutcliffe.
- `table(test_data$Group)` (line 149) returns an empty table: there is no `Group` column.

### Issues found
1. Text predictors are coded inconsistently. `WRB_Group`, `ParentMaterial`, `Income_cla`, `WWFBiomes` and `LandUse` are passed as character columns. randomForest 4.7-1.2 converts them to integer codes separately in each data frame, and treats the codes as ordered numbers. If a category is absent from the test set, later categories get a different code than in training.
   Check: `code/02c_check_text_coding.R`, log `logs/02_text_coding.log`. Same model, test-set median predictions:

   | Seed | R2, script coding | R2, training codes | RMSE, script coding | RMSE, training codes |
   |---|---|---|---|---|
   | 1 | 0.674 | 0.683 | 13.30 | 13.07 |
   | 2 | 0.680 | 0.695 | 13.82 | 13.39 |
   | 3 | 0.644 | 0.657 | 14.54 | 14.17 |

   Lines 104-138 predict the global grid one continent at a time, so the same mechanism can apply there. On the 5,730 soil points, predicting by continent changes predictions by 0.9 (Asia) to 5.1 (South America) percentage points on average. The effect on the published map was not measured (grid input not available).
2. 761 of the 5,730 rows have the same Lat/Long as an earlier row, and 415 are exact duplicates apart from UID (duplicate count includes the fitted values). A random split can put them in both training and test sets.
3. The fitted values in `Final_Data_Fits.xlsx` and in `Pretention_data_Residuals.csv` differ (mean absolute difference 0.82, maximum 8.1): they come from two different fits.
4. 3 rows have an empty `WRB_Group`, 32 an empty `Income_cla`, 8 an empty `WWFBiomes`, 3 an empty `LandUse`. `complete.cases` keeps them; the empty string acts as a category.

## Steps 3-7 - Reproduction on 10 splits (2026-12-30)
Splits: `rsample::initial_split(prop = 0.7, strata = CONTINENT)`, seeds 1-10 (`code/common.R`). All values below: test set, mean over 10 seeds.

### Settings
- The paper text gives no tree count, mtry or node size. 150 trees comes from the script. mtry 9 and node size 5 are package defaults.
- `quantregForest` 1.4-0 with `nthreads = 1` passes its arguments to `randomForest`, so its default node size is 5. Checked: the same seed gives the same forest with the default and with `nodesize = 5`, not with 10 (`results/runs/nodesize_check.csv`).
- With 26 predictors the default mtry would be 8. mtry 9 corresponds to the 27 predictors in the script.
- Text predictors: QRF gets text columns, as in the script. The other models get factors.
- Models other than QRF are not in the authors' script. Their settings are not in the paper; package defaults are used, and larger settings are listed separately as our guess.

### Models (`code/03_paper_models.R`)
- QRF: R2 0.671, RMSE 13.78, MAE 8.53. Paper: 0.67, 13.9, 8.8.
- CART, MARS and boosted trees with defaults: R2 0.436, 0.516, 0.512. Table 4: 0.54, 0.55, 0.67. Not reproduced.
- With larger settings (our guess), CART (cp 0.001) reaches R2 0.546 and boosted trees (500 trees, depth 6) 0.659, but with lower RMSE than Table 4 (16.3 and 13.9 against 18.2 and 15.3).
- Consistency check of Table 4 (`results/table4_consistency.csv`): R2 and RMSE together imply the spread (SD) of the test values, RMSE / sqrt(1 - R2). CART, MARS and boosted trees imply about 27, QRF about 24. The SD in our test sets is about 24. This may mean the QRF row comes from different test data than the other three; the paper does not say.
- Random forest with defaults (no score in the paper): R2 0.696, RMSE 13.17, MAE 8.88.

### Importance and top 5 (`code/05_importance_top5.R`)
- The paper describes permutation importance. Fig. 3 agrees with node purity (Spearman 0.99, same top 5), which is what the script's `varImpPlot` shows without `importance = TRUE`. Agreement with permutation importance: Spearman 0.74, 2 of the top 5.
- The Fig. 3 values in `code/paper_fig3.csv` were read from the bar lengths in the figure image.
- Top 5 only: R2 0.610 against 0.671 with all predictors. Paper: 0.62 against 0.68.

### Gaps (`code/04_gaps.R`)
- The extra predictor in the script is `LandUse`: it is the only one of the 27 that Fig. 3 does not list.
- NDVI and EVI exist in `Final_Data_Fits.xlsx` (sheet Original_Data) as one component each (`NDVI_PCA`, `EVI_PCA`), complete for 5,704 of 5,730 rows.
- A few test rows have a missing value in one tree when all tree values are read. `mean` needs `na.rm = TRUE`; the median in quantregForest already ignores them.

## Part 2 - New models (our extensions, 2026-12-30)
Scripts: `code/06_new_models.R`, `code/07_leave_one_continent_out.R`. Same 10 splits. Tuning: 5-fold CV inside the training rows.
- Lowest RMSE: XGBoost, 13.09 (R2 0.697, MAE 8.67). It beats the script's QRF on RMSE on 10 of 10 splits (-0.69) and QRF with consistent category codes on 10 of 10 (-0.39).
- Lowest MAE: QRF. Consistent codes 8.33, tuned 8.31. XGBoost has a lower MAE than the script's QRF on 2 of 10 splits.
- Tuning QRF gives no gain over the defaults once the category codes are consistent.
- The tuning grids were changed once after a trial on seeds 1-2, because CV had picked values at the edge of the grid. Test scores were visible in that trial but were not used for the choice.
- Leave-one-continent-out (one run per continent), pooled: QRF R2 0.32, RMSE 20.0; XGBoost R2 0.29, RMSE 20.2.
- Run time of the new models: about 20 minutes on 2 cores.
- The row "Mean instead of median" in `results/runs/gaps.csv` was rerun on its own after the `na.rm` fix.

## Part 3-4 - Slides and report (2026-12-30)
- Source deck: `Papers/Soil_Phosphorus_Retention_Presentation_Edited_2.pptx`, not modified. Slides 1-5 of the extended deck are unchanged on screen. Speaker note 5 of slide 5 now introduces the reproduction part.
- Old slide 6 is now the last slide. Changed: conclusion line, source line, speaker note 4, slide number.
- Slides and report read their numbers from `results/`. The build stops if a result no longer supports the wording about the new models.
