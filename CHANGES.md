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
