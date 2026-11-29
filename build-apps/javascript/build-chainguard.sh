#!/usr/bin/env bash
# Migrates the JavaScript demo to Chainguard Libraries and builds it, either
# directly from libraries.cgr.dev or through a pull-through cache.
# Choose with CG_SOURCE=direct|proxy (see ../config.env.example).
#
# This is the path an existing project takes. It starts from the committed
# package.json and package-lock.json (written against the npm registry) and
# runs four steps in a copy under build/chainguard/; the originals are not
# modified.
set -euo pipefail
cd "$(dirname "$0")"
. ../lib/source.sh
resolve_source javascript

OUT=build/chainguard
rm -rf "$OUT" && mkdir -p "$OUT"
cp package.json package-lock.json app.js "$OUT/"
cd "$OUT"

NPM_FLAGS=(--cache .npm-cache --no-audit --no-fund --no-update-notifier --loglevel=error)

echo
echo "== 1. Point npm at Chainguard"
if [ "${CG_SOURCE:-direct}" = direct ] && [ "$LIB_USER" = _token ]; then
  # Writes a project .npmrc with the registry URL and your session token.
  # The token is short-lived; re-run the command when it expires.
  echo "\$ chainctl auth configure-npm"
  chainctl auth configure-npm
else
  # Pull token or pull-through cache: write the same file by hand, in the
  # layout configure-npm uses. Chainguard serves packages it has not rebuilt
  # from /javascript-upstream/, so that path needs the credential too.
  # Like configure-npm, this puts the credential in the project .npmrc
  # (`chainctl libraries remediate --apply` refuses one that defers to an
  # environment variable), so the file is private and build/ is git-ignored.
  REGISTRY_KEY="${LIB_URL#*:}"   # //host/path/
  (
    umask 077
    {
      echo "registry=$LIB_URL"
      if [ -n "$LIB_USER" ]; then
        AUTH="$(printf '%s:%s' "$LIB_USER" "$LIB_PASS" | base64 | tr -d '\n')"
        echo "$REGISTRY_KEY:_auth=$AUTH"
        if [ "$REGISTRY_KEY" = "//libraries.cgr.dev/javascript/" ]; then
          echo "//libraries.cgr.dev/javascript-upstream/:_auth=$AUTH"
        fi
      fi
    } >.npmrc
  )
  echo "Wrote .npmrc for $LIB_URL"
fi

echo
echo "== 2. Rewrite the lockfile for Chainguard's packages"
# Chainguard rebuilds packages from source, so their checksums differ from
# the ones the lockfile recorded from the npm registry. update-hashes points
# each entry at Chainguard and adds the Chainguard checksum, keeping every
# locked version as it is.
if [ "${CG_SOURCE:-direct}" = direct ]; then
  if [ "$LIB_USER" = _token ]; then
    echo "\$ chainctl libraries update-hashes"
    chainctl libraries update-hashes | tail -6
  else
    echo "\$ chainctl libraries update-hashes   (pull token from the environment)"
    CHAINCTL_REGISTRY_USERNAME="$LIB_USER" CHAINCTL_REGISTRY_PASSWORD="$LIB_PASS" \
      chainctl libraries update-hashes | tail -6
  fi
else
  # Check against the cache the build installs from, with your login there.
  echo "\$ chainctl libraries update-hashes --registry-url $LIB_URL"
  if [ -n "$LIB_USER" ]; then
    CHAINCTL_REGISTRY_USERNAME="$LIB_USER" CHAINCTL_REGISTRY_PASSWORD="$LIB_PASS" \
      chainctl libraries update-hashes --registry-url "$LIB_URL" | tail -6
  else
    chainctl libraries update-hashes --registry-url "$LIB_URL" --no-auth | tail -6
  fi
fi

echo
echo "== 3. Adopt Chainguard's CVE remediations"
# Lists the CVEs Chainguard's VEX feed cites against the locked versions and
# the -cgr.N build that fixes each, then pins those builds in package.json
# and the lockfile. Nothing is substituted silently: a range such as ^4.17.20
# never matches 4.17.20-cgr.5.
remediate() {
  echo "\$ chainctl libraries remediate"
  chainctl libraries remediate
  echo "\$ chainctl libraries remediate --apply"
  chainctl libraries remediate --apply | tail -3
}
if [ "${CG_SOURCE:-direct}" = direct ]; then
  remediate
else
  # Discovery talks to libraries.cgr.dev and needs a chainctl session even
  # when installs go through a cache. Not every cache layout is supported,
  # so a failure here leaves the build unremediated instead of stopping it.
  remediate || echo "warning: remediation was not applied; continuing without it" >&2
fi

echo
echo "== 4. Install and run"
echo "\$ npm ci"
npm ci "${NPM_FLAGS[@]}"
cd - >/dev/null

../lib/summarize.sh javascript "$OUT"

echo "== Run"
node "$OUT/app.js"
