#!/usr/bin/env bash
# Runs the demo app from a finished build: run.sh <build/upstream|build/chainguard>
# The classpath is the app's classes plus the jars Maven copied to target/lib.
set -euo pipefail
cd "$(dirname "$0")"
OUT="$1"

# Use the JDK Maven itself runs on, so `java` does not have to be on PATH.
JAVA_HOME_DIR="$(mvn -v | sed -n 's/.*runtime: //p')"
"$JAVA_HOME_DIR/bin/java" -cp "$OUT/target/classes:$OUT/target/lib/*" com.example.demo.App
