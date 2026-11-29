#!/usr/bin/env bash
# Builds and runs the same Java demo with libraries from Chainguard, either
# directly from libraries.cgr.dev or through a pull-through cache.
# Choose with CG_SOURCE=direct|proxy (see ../config.env.example).
set -euo pipefail
cd "$(dirname "$0")"
. ../lib/source.sh
resolve_source java

OUT=build/chainguard
rm -rf "$OUT" && mkdir -p "$OUT"

# Same pom.xml as the upstream build. Two things change:
#   -s settings-chainguard.xml   mirrors every repository to $LIB_URL
#   -P chainguard-remediated     pom.xml profile that selects Chainguard's
#                                back-ported commons-io (2.11.0-0.cgr.2)
# The remediated builds have their own repository; chainguard-remediated-repo
# (in the settings file) adds it, unless a proxy URL already includes it.
PROFILES=chainguard-remediated
if [ -n "$LIB_REMEDIATED_URL" ]; then
  PROFILES="$PROFILES,chainguard-remediated-repo"
fi

mvn -B -s settings-chainguard.xml -P "$PROFILES" \
  -Dmaven.repo.local="$OUT/m2" -Ddemo.out="$OUT" \
  clean package >"$OUT/build.log" 2>&1 || {
  tail -40 "$OUT/build.log" >&2
  exit 1
}

../lib/summarize.sh java "$OUT"

echo "== Run"
./run.sh "$OUT"
