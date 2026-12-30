#!/usr/bin/env bash
# Runs once when the Codespace is created.
set -e

# System libraries: tcl/tk for ie2misc, libuv for fs (officer/flextable), LibreOffice for PDF export
sudo apt-get update -qq && sudo apt-get install -y -qq libtcl8.6 libtk8.6 libuv1 \
  libreoffice-impress libreoffice-writer poppler-utils fonts-crosextra-caladea fonts-crosextra-carlito python3-venv

# R packages at the versions recorded in renv.lock
Rscript -e 'renv::restore(prompt = FALSE)'

# Claude Code CLI (the VS Code extension is installed via devcontainer.json)
curl -fsSL https://claude.ai/install.sh | bash || echo "Claude Code CLI install failed; the VS Code extension still works."

Rscript -e 'ip <- installed.packages()[, c("Package","Version")]; print(ip[ip[,1] %in% c("quantregForest","randomForest","rsample","caret","rpart","earth","gbm","ie2misc"), ])'
echo "Setup finished."
