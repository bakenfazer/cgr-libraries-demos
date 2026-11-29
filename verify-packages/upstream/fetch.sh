#!/usr/bin/env bash
# Section 1 of ../README.md: pull the demo packages from the public registries.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p upstream/{java,python,javascript}

echo "== Java, from Maven Central"
curl -fL -o upstream/java/spring-core-6.2.8.jar \
  https://repo1.maven.org/maven2/org/springframework/spring-core/6.2.8/spring-core-6.2.8.jar
curl -fL -o upstream/java/ojdbc11-23.26.0.0.0.jar \
  https://repo1.maven.org/maven2/com/oracle/database/jdbc/ojdbc11/23.26.0.0.0/ojdbc11-23.26.0.0.0.jar

echo "== Python, from PyPI"
python3 -m pip download --no-deps --only-binary=:all: --ignore-requires-python --no-cache-dir \
  --index-url https://pypi.org/simple/ \
  -d upstream/python requests==2.34.2 databricks-connect==18.2.9

echo "== JavaScript, from the npm registry"
npm pack axios@1.21.1 ag-grid-enterprise@36.3.0 \
  --registry=https://registry.npmjs.org/ \
  --pack-destination upstream/javascript
