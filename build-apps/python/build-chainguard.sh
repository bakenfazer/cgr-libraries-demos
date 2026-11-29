#!/usr/bin/env bash
# Builds and runs the same Python demo with packages from Chainguard, either
# directly from libraries.cgr.dev or through a pull-through cache.
# Choose with CG_SOURCE=direct|proxy (see ../config.env.example).
set -euo pipefail
cd "$(dirname "$0")"
. ../lib/source.sh
resolve_source python

OUT=build/chainguard
rm -rf "$OUT" && mkdir -p "$OUT"

python3 -m venv "$OUT/.venv"

# pip takes its credentials inside the index URL. Build the URLs in the
# environment only (never on the command line or on disk), percent-encoding
# both parts. For a Chainguard pull token, pip needs any "/" in the identity
# replaced with "_".
with_credentials() {
  [ -n "$LIB_USER" ] || { printf '%s' "$1"; return; }
  URL="$1" python3 -I -c '
import os
from urllib.parse import quote, urlsplit, urlunsplit
u = urlsplit(os.environ["URL"])
user = os.environ["LIB_USER"]
if u.hostname == "libraries.cgr.dev":
    user = user.replace("/", "_")
auth = quote(user, safe="") + ":" + quote(os.environ["LIB_PASS"], safe="")
print(urlunsplit(u._replace(netloc=auth + "@" + u.netloc)), end="")
'
}

# Same requirements.txt, same command as the upstream build. The only change
# is where pip looks: the Chainguard index, plus the index of Chainguard's
# CVE-remediated builds. A remediated build such as flask 3.1.2+cgr.1
# satisfies the pin "Flask==3.1.2" and outranks the plain 3.1.2, so pip
# selects it without any change to requirements.txt.
export PIP_CONFIG_FILE=/dev/null
PIP_INDEX_URL="$(with_credentials "$LIB_URL")"
export PIP_INDEX_URL
if [ -n "$LIB_REMEDIATED_URL" ]; then
  PIP_EXTRA_INDEX_URL="$(with_credentials "$LIB_REMEDIATED_URL")"
  export PIP_EXTRA_INDEX_URL
fi

"$OUT/.venv/bin/python" -m pip install --quiet --no-cache-dir \
  --disable-pip-version-check --report "$OUT/pip-report.json" -r requirements.txt

../lib/summarize.sh python "$OUT"

echo "== Run"
"$OUT/.venv/bin/python" app.py
