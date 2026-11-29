# Chainguard Libraries Demos

Two demos that show what you get when Java, Python and JavaScript
dependencies come from [Chainguard Libraries](https://edu.chainguard.dev/chainguard/libraries/)
instead of the public registries. Each one lives in its own directory with its
own README and is run from inside that directory.

| Demo                                   | What it shows                                                                                                   |
|----------------------------------------|-----------------------------------------------------------------------------------------------------------------|
| [`verify-packages/`](verify-packages/) | Download six packages twice, from upstream and from Chainguard, then compare checksums and verify provenance.   |
| [`build-apps/`](build-apps/)           | Build three small apps twice, from upstream and from Chainguard, and classify where every dependency came from. |

## verify-packages

The short one. It pulls two packages per ecosystem, one that Chainguard builds
from source and one that Chainguard passes through from upstream, into
`upstream/` and `chainguard/`. `chainctl libraries verify` then shows which
files Chainguard built, and the SBOMs that come with them.

```sh
cd verify-packages
export CG_ORG=example.com        # your Chainguard organization
./upstream/fetch.sh
./chainguard/fetch.sh
./verify.sh
```

## build-apps

The longer one. A Java, a Python and a JavaScript app are each built from the
same source against the public registry and against Chainguard Libraries. The
dependencies are chosen so the Chainguard build contains all three kinds of
library: built by Chainguard, remediated by Chainguard (a CVE fix back-ported
to an older version), and upstream fallback. The Chainguard build can pull
directly from `libraries.cgr.dev` or through a repository manager such as
JFrog Artifactory or Sonatype Nexus.

See [`build-apps/README.md`](build-apps/README.md) for the build and verify
steps.

## Requirements

Both demos need a Chainguard organization with the Libraries entitlement and
a `chainctl auth login` session. Tools: `chainctl`, `curl`, `jq`, `unzip`,
`python3` with pip and venv, Node.js with `npm`, and for `build-apps` Maven
with a JDK (17 or later).

No credentials are stored in this repository. The scripts take a short-lived
token from your `chainctl` session, or read pull tokens and proxy logins from
environment variables or an untracked `config.env`.
