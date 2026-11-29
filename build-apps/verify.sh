#!/usr/bin/env bash
# Shows which libraries in each finished build were built by Chainguard, and
# classifies every direct dependency of the Chainguard build as:
#
#   chainguard-remediated  built by Chainguard with a back-ported CVE fix
#   chainguard-built       built from source by Chainguard
#   upstream               passed through from the public registry
#
# Run the build scripts first.
#
#   verify.sh [java|python|javascript ...]     (default: all three)
#
# Requires: chainctl auth login. This holds for proxy mode too: verification
# checks the artifacts against Chainguard, wherever they were downloaded from.
set -uo pipefail
cd "$(dirname "$0")"

if [ -f config.env ]; then
  set -a
  # shellcheck disable=SC1091
  . ./config.env
  set +a
fi

# verify reports 0% instead of failing when it has no credentials.
chainctl auth token --audience=libraries.cgr.dev >/dev/null 2>&1 || {
  echo "No Chainguard session. Run: chainctl auth login" >&2
  exit 1
}

# Needed only if you belong to more than one organization; without it
# chainctl stops with "Invalid selection". Set CG_ORG in config.env.
PARENT=()
[ -n "${CG_ORG:-}" ] && PARENT=(--parent "$CG_ORG")

# What chainctl inspects for each ecosystem.
targets() {
  case "$1" in
    java)       ls "java/build/$2"/target/lib/*.jar 2>/dev/null ;;
    python)     [ -d "python/build/$2/.venv" ] && echo "python/build/$2/.venv" ;;
    javascript) [ -f "javascript/build/$2/package-lock.json" ] && echo "javascript/build/$2/package-lock.json" ;;
  esac
}

[ $# -gt 0 ] || set -- java python javascript

for eco in "$@"; do
  case "$eco" in java | python | javascript) ;; *)
    echo "unknown ecosystem: $eco" >&2
    exit 1
    ;;
  esac
  for build in upstream chainguard; do
    echo
    echo "== $eco, $build build"
    files="$(targets "$eco" "$build")"
    if [ -z "$files" ]; then
      echo "   not built yet; run $eco/build-$build.sh"
      continue
    fi
    echo "\$ chainctl libraries verify --detailed -o json ..."
    # shellcheck disable=SC2086
    chainctl libraries verify ${PARENT[@]+"${PARENT[@]}"} --detailed -o json $files |
      ./lib/classify.py "$eco" "$build" || {
      echo "   verification failed; if you belong to several organizations, set CG_ORG" >&2
    }
  done
done
