#!/usr/bin/env bash
# Section 2 of ../README.md: pull the same packages from Chainguard Libraries.
# Requires: chainctl auth login
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p chainguard/{java,python,javascript}

# Short-lived session token, held only in this process.
CG_TOKEN=$(chainctl auth token --audience=libraries.cgr.dev) || {
  echo "No Chainguard session. Run: chainctl auth login" >&2
  exit 1
}

echo "== Java, from libraries.cgr.dev/java/"
curl -fL -u "_token:$CG_TOKEN" -o chainguard/java/spring-core-6.2.8.jar \
  https://libraries.cgr.dev/java/org/springframework/spring-core/6.2.8/spring-core-6.2.8.jar
curl -fL -u "_token:$CG_TOKEN" -o chainguard/java/ojdbc11-23.26.0.0.0.jar \
  https://libraries.cgr.dev/java/com/oracle/database/jdbc/ojdbc11/23.26.0.0.0/ojdbc11-23.26.0.0.0.jar

echo "== Python, from libraries.cgr.dev/python/simple/"
python3 -m pip download --no-deps --only-binary=:all: --ignore-requires-python --no-cache-dir \
  --index-url "https://_token:$CG_TOKEN@libraries.cgr.dev/python/simple/" \
  -d chainguard/python requests==2.34.2 databricks-connect==18.2.9

echo "== JavaScript, from libraries.cgr.dev/javascript/"
npm pack axios@1.21.1 ag-grid-enterprise@36.3.0 \
  --registry=https://libraries.cgr.dev/javascript/ \
  "--//libraries.cgr.dev/:_authToken=$CG_TOKEN" \
  --pack-destination chainguard/javascript
