#!/usr/bin/env bash
# Runs once when the Codespace is created.
set -e

# R packages (binary builds from Posit Package Manager, preconfigured in the rocker image)
Rscript -e 'install.packages(c(
  "renv", "data.table", "ggplot2", "quantregForest", "randomForest", "rsample",
  "Metrics", "here", "caret", "rpart", "earth", "gbm", "readxl", "VeryLargeIntegers",
  "ranger", "xgboost", "lightgbm", "Cubist", "kernlab", "officer", "flextable"
))'

# ie2misc is used by the original script; it may be archived on CRAN, so do not fail on it
Rscript -e 'tryCatch(install.packages("ie2misc"), error = function(e) message("ie2misc not installed: ", conditionMessage(e)))' || true

# Claude Code CLI (the VS Code extension is installed via devcontainer.json)
curl -fsSL https://claude.ai/install.sh | bash || echo "Claude Code CLI install failed; the VS Code extension still works."

Rscript -e 'ip <- installed.packages()[, c("Package","Version")]; print(ip[ip[,1] %in% c("quantregForest","randomForest","rsample","caret","rpart","earth","gbm","ie2misc"), ])'
echo "Setup finished."
