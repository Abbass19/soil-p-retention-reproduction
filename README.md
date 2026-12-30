# Soil phosphorus retention: reproduction of McDowell et al. (2026)

Reruns the modelling part of "A global dataset and map of soil phosphorus retention/sorption for assessing phosphorus use efficiency and loss to water", Scientific Data 13, 1289, [doi:10.1038/s41597-026-07410-0](https://doi.org/10.1038/s41597-026-07410-0). Data and code: Figshare item 28612607.

AI4EO course project, M2 Data Science, Lebanese University.

## Run everything
```bash
./run_all.sh
```
Downloads the data, runs all models, and rebuilds tables, figures, slides and report. CPU only, @TIME@ on 2 cores. To run single steps: `./run_all.sh 08_tables_figures 09_build_deck`.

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
@TABLE@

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
@NEW@

`original_code/` holds the authors' script unchanged.
