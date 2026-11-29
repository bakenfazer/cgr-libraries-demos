#!/usr/bin/env bash
# Builds and runs the JavaScript demo with packages from the npm registry.
set -euo pipefail
cd "$(dirname "$0")"

OUT=build/upstream
rm -rf "$OUT" && mkdir -p "$OUT"
cp package.json package-lock.json app.js "$OUT/"

echo "== Source: npm registry (upstream)"
echo "== URL:    https://registry.npmjs.org/"

# A config file of its own and an empty cache: nothing from ~/.npmrc or an
# earlier install can change where packages come from.
cat >"$OUT/.npmrc" <<'NPMRC'
registry=https://registry.npmjs.org/
NPMRC

# npm ci installs exactly what the committed package-lock.json records.
(cd "$OUT" && npm ci --userconfig .npmrc --cache .npm-cache \
  --no-audit --no-fund --no-update-notifier --loglevel=error)

../lib/summarize.sh javascript "$OUT"

echo "== Run"
node "$OUT/app.js"
