#!/usr/bin/env bash
# Sections 3-5 of README.md: compare bytes, verify what Chainguard built, and
# show the SBOMs. Run upstream/fetch.sh and chainguard/fetch.sh first.
# Requires: chainctl auth login
set -uo pipefail
cd "$(dirname "$0")"

# Organization with the Libraries entitlement, e.g. export CG_ORG=example.com
: "${CG_ORG:?Set CG_ORG to your Chainguard organization, e.g. export CG_ORG=example.com}"

# verify reports 0% instead of failing when it has no credentials.
chainctl auth token --audience=libraries.cgr.dev >/dev/null 2>&1 || {
  echo "No Chainguard session. Run: chainctl auth login" >&2
  exit 1
}

echo "== Checksums: fallback packages match upstream, Chainguard builds differ"
shasum -a 256 {upstream,chainguard}/*/*

echo
echo "== Pulled from upstream: 0 of 6 verify"
chainctl libraries verify --parent "$CG_ORG" --detailed \
  upstream/java/*.jar upstream/python/*.whl upstream/javascript/*.tgz

echo
echo "== Pulled from Chainguard: 3 of 6 verify"
rm -rf attestations
chainctl libraries verify --parent "$CG_ORG" --detailed \
  chainguard/java/*.jar chainguard/python/*.whl chainguard/javascript/*.tgz \
  --output-attestations --output-dir attestations

echo
echo "== SBOMs: who created them"
echo "-- spring-core"
jq '.creationInfo' attestations/org/springframework/spring-core/6.2.8/spring-core-6.2.8.spdx.json
echo "-- requests"
jq '.creationInfo' attestations/requests/2.34.2/requests-2.34.2-py3-none-any.whl.sbom.spdx.json
echo "-- axios"
jq '.creationInfo' attestations/axios/1.21.1/axios-sbom-1.21.1.spdx.json
echo "-- requests (embedded in the wheel)"
unzip -p chainguard/python/requests-2.34.2-py3-none-any.whl '*.dist-info/sboms/sbom.spdx.json' | jq '.creationInfo'
