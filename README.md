# Soil phosphorus retention: reproduction of McDowell et al. (2026)

Reruns the modelling part of "A global dataset and map of soil phosphorus retention/sorption for assessing phosphorus use efficiency and loss to water", Scientific Data 13, 1289, [doi:10.1038/s41597-026-07410-0](https://doi.org/10.1038/s41597-026-07410-0). Data and code: Figshare item 28612607.

AI4EO course project, M2 Data Science, Lebanese University.

## Run everything
```bash
./run_all.sh
```
Downloads the data, runs all models, and rebuilds tables, figures, slides and report. CPU only, about 45 minutes on 2 cores. To run single steps: `./run_all.sh 08_tables_figures 09_build_deck`.

## Environment
- Open the repo in a GitHub Codespace; `.devcontainer/setup.sh` installs everything.
- Elsewhere: R 4.4, then `Rscript -e 'renv::restore()'`. Also needed: LibreOffice, Python 3 with venv, and on Linux `libtcl8.6 libtk8.6 libuv1`.
- R package versions: `renv.lock`, main ones in `results/software_versions.csv`. Python packages (slides only): `requirements.txt`.

## Outputs
| Path | Content |
|---|---|
| `presentation/Soil_Phosphorus_Retention_Presentation_Extended.pptx`, `.pdf` | Team deck plus reproduction slides |
| `report/Reproduction_Report.docx`, `.pdf` | Report |
| `results/comparison_table.csv` | All models; paper's models and our extensions in separate sections |
| `results/gap_effects.csv` | Effect of each paper-vs-code gap |
| `results/importance.csv`, `results/top5_experiment.csv` | Importance ranking and top-5 test |
| `results/new_models_vs_qrf.csv`, `results/leave_one_continent_out.csv` | New models against QRF; continent test |
| `results/runs/` | Score of every model on every split |
| `CHANGES.md` | Log of errors, changes and checks |

## Paper vs ours (test set, mean ± SD over 10 splits)
<!-- table -->
**A. Paper's models, package defaults**

| Model | R2 paper | R2 ours (cor²) | R2 ours (1-SSE/SST) | RMSE paper | RMSE ours | MAE paper | MAE ours |
|---|---|---|---|---|---|---|---|
| CART | 0.54 | 0.436 ± 0.022 | 0.434 | 18.2 | 17.87 ± 0.39 | 13.1 | 12.95 ± 0.19 |
| MARS | 0.55 | 0.516 ± 0.017 | 0.514 | 18.0 | 16.56 ± 0.41 | 13.4 | 11.93 ± 0.25 |
| Gradient boosted trees | 0.67 | 0.512 ± 0.013 | 0.508 | 15.3 | 16.66 ± 0.31 | 10.6 | 12.19 ± 0.19 |
| QRF (script settings) | 0.67 | 0.671 ± 0.024 | 0.663 | 13.9 | 13.78 ± 0.61 | 8.8 | 8.53 ± 0.35 |
| QRF (nodesize 10) | - | 0.668 ± 0.022 | 0.659 | - | 13.86 ± 0.58 | - | 8.70 ± 0.35 |
| Random forest | - | 0.696 ± 0.018 | 0.693 | - | 13.17 ± 0.47 | - | 8.88 ± 0.29 |

**A2. Paper's models, larger settings (our guess)**

| Model | R2 paper | R2 ours (cor²) | R2 ours (1-SSE/SST) | RMSE paper | RMSE ours | MAE paper | MAE ours |
|---|---|---|---|---|---|---|---|
| CART (cp 0.001) | - | 0.546 ± 0.026 | 0.531 | - | 16.27 ± 0.60 | - | 11.07 ± 0.37 |
| MARS (degree 2) | - | 0.515 ± 0.026 | 0.512 | - | 16.58 ± 0.57 | - | 11.78 ± 0.34 |
| Gradient boosted trees (500 trees, depth 6) | - | 0.659 ± 0.019 | 0.658 | - | 13.89 ± 0.50 | - | 9.60 ± 0.29 |

**B. Our extensions (tuned by 5-fold CV in training)**

| Model | R2 paper | R2 ours (cor²) | R2 ours (1-SSE/SST) | RMSE paper | RMSE ours | MAE paper | MAE ours |
|---|---|---|---|---|---|---|---|
| XGBoost | - | 0.697 ± 0.018 | 0.696 | - | 13.09 ± 0.46 | - | 8.67 ± 0.26 |
| LightGBM | - | 0.696 ± 0.017 | 0.695 | - | 13.12 ± 0.44 | - | 8.69 ± 0.27 |
| Random forest (ranger) | - | 0.694 ± 0.018 | 0.691 | - | 13.21 ± 0.48 | - | 8.89 ± 0.30 |
| Cubist | - | 0.682 ± 0.021 | 0.679 | - | 13.44 ± 0.53 | - | 8.81 ± 0.28 |
| QRF tuned | - | 0.682 ± 0.023 | 0.677 | - | 13.50 ± 0.59 | - | 8.31 ± 0.37 |
| SVM (RBF kernel) | - | 0.636 ± 0.026 | 0.633 | - | 14.39 ± 0.61 | - | 9.46 ± 0.33 |

<!-- table -->

## What matched
- QRF: all three metrics within one SD.
- Five leading predictors and almost the full ranking of Fig. 3 (Spearman 0.99, node purity).
- Top-5 test: R2 falls by 0.06, as in the paper.

## What did not match
- CART, MARS and boosted trees: R2 lower than in Table 4 at package defaults. The paper gives no settings for them.
- The script has 27 predictors, the paper 26. The extra one is land use; it has almost no effect.
- The paper describes permutation importance, but Fig. 3 matches node purity.

## Not checked
- Global maps and P20/P80: the prediction grid is not published.
- The exact published split: the script sets no seed.

## New models
- XGBoost has the lowest RMSE and beats QRF on all 10 splits. QRF keeps the lower MAE.
- On an unseen continent both models drop to R2 of about 0.3, and XGBoost loses its advantage.

`original_code/` holds the authors' script unchanged.
