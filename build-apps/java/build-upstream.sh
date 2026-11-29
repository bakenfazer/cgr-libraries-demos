#!/usr/bin/env bash
# Builds and runs the Java demo with libraries from Maven Central.
set -euo pipefail
cd "$(dirname "$0")"

OUT=build/upstream
rm -rf "$OUT" && mkdir -p "$OUT"

echo "== Source: Maven Central (upstream)"
echo "== URL:    https://repo.maven.apache.org/maven2/"

# The empty local repository forces real downloads; Maven logs nothing for
# artifacts it already has in ~/.m2.
mvn -B -s settings-upstream.xml \
  -Dmaven.repo.local="$OUT/m2" -Ddemo.out="$OUT" \
  clean package >"$OUT/build.log" 2>&1 || {
  tail -40 "$OUT/build.log" >&2
  exit 1
}

../lib/summarize.sh java "$OUT"

echo "== Run"
./run.sh "$OUT"
