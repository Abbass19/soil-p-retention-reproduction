#!/usr/bin/env bash
# Reruns everything. With arguments, runs only those steps, e.g. ./run_all.sh 04_gaps 08_tables_figures
set -euo pipefail
cd "$(dirname "$0")"
STEPS=("$@")
[ $# -eq 0 ] && STEPS=(01_download_data 02a_rebuild_input 02b_PRet_For_Paper_adapted 02c_check_text_coding 03_paper_models
  04_gaps 05_importance_top5 06_new_models 07_leave_one_continent_out 08_tables_figures 09_build_deck 10_build_report 11_update_readme)
[ $# -eq 0 ] && rm -rf .cache   # full rerun: do not reuse finished fits
for s in "${STEPS[@]}"; do
  echo "$(date +%T) start $s"
  if [ -f "code/$s.py" ]; then
    [ -d .venv ] || { python3 -m venv .venv && .venv/bin/pip -q install -r requirements.txt; }
    .venv/bin/python "code/$s.py" > "logs/$s.log" 2>&1
  else
    Rscript "code/$s.R" > "logs/$s.log" 2>&1
  fi
done
echo "ALLDONE $(date +%T)"
