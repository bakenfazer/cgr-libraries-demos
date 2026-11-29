#!/usr/bin/env bash
# Builds and runs the Python demo with packages from PyPI.
set -euo pipefail
cd "$(dirname "$0")"

OUT=build/upstream
rm -rf "$OUT" && mkdir -p "$OUT"

echo "== Source: PyPI (upstream)"
echo "== URL:    https://pypi.org/simple/"

python3 -m venv "$OUT/.venv"

# No user pip.conf and no cache: nothing on this workstation can change
# where packages come from.
PIP_CONFIG_FILE=/dev/null \
PIP_INDEX_URL="https://pypi.org/simple/" \
  "$OUT/.venv/bin/python" -m pip install --quiet --no-cache-dir \
  --disable-pip-version-check --report "$OUT/pip-report.json" -r requirements.txt

../lib/summarize.sh python "$OUT"

echo "== Run"
"$OUT/.venv/bin/python" app.py
