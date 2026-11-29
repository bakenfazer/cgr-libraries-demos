# Sourced by each build-chainguard.sh. Decides where Chainguard Libraries are
# pulled from and with which credentials, so the three demos share one switch.
#
#   resolve_source <java|python|javascript>
#
# sets and exports:
#   LIB_URL     repository URL the build tool should use
#   LIB_REMEDIATED_URL
#               second repository holding Chainguard's CVE-remediated builds
#               (Java and Python only; empty when there is none to add)
#   LIB_USER    basic-auth username (may be empty for an anonymous proxy)
#   LIB_PASS    basic-auth password (may be empty for an anonymous proxy)
#   LIB_DESC    one-line description for the build output
#
# Settings come from the environment or from build-apps/config.env (see
# config.env.example). Nothing here writes a credential to disk.

DEMO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

if [ -f "$DEMO_ROOT/config.env" ]; then
  set -a
  # shellcheck disable=SC1091
  . "$DEMO_ROOT/config.env"
  set +a
fi

die() {
  echo "error: $*" >&2
  exit 1
}

resolve_source() {
  # JavaScript has no separate remediated repository: the -cgr.N builds are
  # served from the same registry.
  local eco="$1" upper path remediated_path
  case "$eco" in
    java)       upper=JAVA;       path="java/";          remediated_path="java-remediated/" ;;
    python)     upper=PYTHON;     path="python/simple/"; remediated_path="python-remediated/simple/" ;;
    javascript) upper=JAVASCRIPT; path="javascript/";    remediated_path="" ;;
    *) die "unknown ecosystem: $eco" ;;
  esac

  case "${CG_SOURCE:-direct}" in
    direct)
      LIB_URL="https://libraries.cgr.dev/$path"
      LIB_REMEDIATED_URL="${remediated_path:+https://libraries.cgr.dev/$remediated_path}"
      local id_var="CHAINGUARD_${upper}_IDENTITY_ID" token_var="CHAINGUARD_${upper}_TOKEN"
      if [ -n "${!id_var:-}" ] && [ -n "${!token_var:-}" ]; then
        # Pull token, as printed by:
        #   chainctl auth pull-token --output env --repository=<ecosystem>
        LIB_USER="${!id_var}"
        LIB_PASS="${!token_var}"
        LIB_DESC="libraries.cgr.dev (direct, pull token)"
      else
        # Short-lived session token from the local chainctl login.
        LIB_USER="_token"
        LIB_PASS="$(chainctl auth token --audience=libraries.cgr.dev 2>/dev/null)" ||
          die "no Chainguard session. Run: chainctl auth login
       (or set $id_var and $token_var to use a pull token)"
        LIB_DESC="libraries.cgr.dev (direct, chainctl session token)"
      fi
      ;;
    proxy)
      local url_var="PROXY_${upper}_URL"
      LIB_URL="${!url_var:-}"
      [ -n "$LIB_URL" ] || die "CG_SOURCE=proxy needs $url_var (see config.env.example)"
      case "$LIB_URL" in */) ;; *) LIB_URL="$LIB_URL/" ;; esac
      # Optional. Leave unset when $url_var is a virtual or group repository
      # that already includes the remediated remote.
      local remediated_var="PROXY_${upper}_REMEDIATED_URL"
      LIB_REMEDIATED_URL="${!remediated_var:-}"
      case "$LIB_REMEDIATED_URL" in "" | */) ;; *) LIB_REMEDIATED_URL="$LIB_REMEDIATED_URL/" ;; esac
      LIB_USER="${PROXY_USERNAME:-}"
      LIB_PASS="${PROXY_PASSWORD:-}"
      if [ -n "$LIB_USER" ]; then
        LIB_DESC="pull-through cache (authenticated as $LIB_USER)"
      else
        LIB_DESC="pull-through cache (anonymous)"
      fi
      ;;
    *) die "CG_SOURCE must be 'direct' or 'proxy', not '${CG_SOURCE}'" ;;
  esac

  export LIB_URL LIB_REMEDIATED_URL LIB_USER LIB_PASS LIB_DESC
  echo "== Source: $LIB_DESC"
  echo "== URL:    $LIB_URL"
  if [ -n "$LIB_REMEDIATED_URL" ]; then
    echo "==         $LIB_REMEDIATED_URL (remediated)"
  fi
}
