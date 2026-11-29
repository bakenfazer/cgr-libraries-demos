# Build the Same App from Upstream and from Chainguard Libraries

Three small applications, one per ecosystem, each built twice from the same
source: once from the public registry, once from Chainguard Libraries.

Each app deliberately mixes three kinds of library, so the Chainguard build
shows all of them:

| Type                    | What it is                                                                                           |
|-------------------------|------------------------------------------------------------------------------------------------------|
| `chainguard-built`      | Built from source by Chainguard.                                                                     |
| `chainguard-remediated` | An older version with a known CVE, rebuilt by Chainguard with the fix back-ported (version ends in `cgr.N`). |
| `upstream`              | Not built by Chainguard; passed through from the public registry by Chainguard's upstream fallback.  |

The Chainguard build can pull directly from `libraries.cgr.dev` or through a
pull-through cache such as JFrog Artifactory or Sonatype Nexus.

Needs: `chainctl`, Maven with a JDK (17 or later), `python3` with pip and
venv, and Node.js with `npm`.

## Libraries used

"Upstream build" is the version the dependency file pins. "Chainguard build"
is what the Chainguard build installs and its type, as reported by
`./verify.sh` on 2026-11-29. The remediated versions and the CVEs they fix
come from Chainguard's public VEX feed,
<https://libraries.cgr.dev/openvex/v1/all.json>.

### Java (`java/pom.xml`)

| Library                                       | Upstream build | Chainguard build | Type                    | CVEs fixed by the back-port |
|-----------------------------------------------|----------------|------------------|-------------------------|-----------------------------|
| `commons-io:commons-io`                       | 2.11.0         | 2.11.0-0.cgr.2   | `chainguard-remediated` | CVE-2024-47554              |
| `org.apache.commons:commons-collections4`     | 4.6.0          | 4.6.0            | `chainguard-built`      |                             |
| `org.apache.commons:commons-lang3`            | 3.22.0         | 3.22.0           | `chainguard-built`      |                             |
| `com.google.code.gson:gson`                   | 2.15.0         | 2.15.0           | `chainguard-built`      |                             |
| `com.google.guava:guava`                      | 33.8.0-jre     | 33.8.0-jre       | `chainguard-built`      |                             |
| `com.fasterxml.jackson.core:jackson-databind` | 2.22.4         | 2.22.4           | `chainguard-built`      |                             |
| `org.slf4j:slf4j-api`                         | 2.0.20         | 2.0.20           | `chainguard-built`      |                             |
| `ch.qos.logback:logback-classic`              | 1.6.7          | 1.6.7            | `upstream`              |                             |
| `com.oracle.database.jdbc:ojdbc11`            | 23.26.0.0.0    | 23.26.0.0.0      | `upstream`              |                             |

### Python (`python/requirements.txt`)

| Library           | Upstream build | Chainguard build | Type                    | CVEs fixed by the back-port |
|-------------------|----------------|------------------|-------------------------|-----------------------------|
| `Flask`           | 3.1.2          | 3.1.2+cgr.1      | `chainguard-remediated` | CVE-2026-27205              |
| `Jinja2`          | 3.1.5          | 3.1.5+cgr.1      | `chainguard-remediated` | CVE-2025-27516              |
| `requests`        | 2.32.5         | 2.32.5+cgr.1     | `chainguard-remediated` | CVE-2026-25645              |
| `attrs`           | 26.1.0         | 26.1.0           | `chainguard-built`      |                             |
| `click`           | 8.5.1          | 8.5.1            | `chainguard-built`      |                             |
| `packaging`       | 26.3           | 26.3             | `chainguard-built`      |                             |
| `rich`            | 15.0.0         | 15.0.0           | `chainguard-built`      |                             |
| `python-dateutil` | 4.0.0          | 4.0.0            | `upstream`              |                             |

### JavaScript (`javascript/package.json`)

| Library     | Upstream build | Chainguard build | Type                    | CVEs fixed by the back-port |
|-------------|----------------|------------------|-------------------------|-----------------------------|
| `axios`     | 1.7.9          | 1.7.9-cgr.20     | `chainguard-remediated` | 30, from CVE-2025-27152 to CVE-2026-67319 |
| `express`   | 4.18.2         | 4.18.2-cgr.2     | `chainguard-remediated` | CVE-2024-29041, CVE-2024-43796 |
| `lodash`    | 4.17.20        | 4.17.20-cgr.5    | `chainguard-remediated` | CVE-2020-28500, CVE-2021-23337, CVE-2025-13465, CVE-2026-2950, CVE-2026-4800 |
| `chalk`     | 6.0.1          | 6.0.1            | `chainguard-built`      |                             |
| `commander` | 15.1.0         | 15.1.0           | `chainguard-built`      |                             |
| `uuid`      | 14.0.3         | 14.0.3           | `chainguard-built`      |                             |
| `dayjs`     | 1.11.23        | 1.11.23          | `upstream`              |                             |
| `zod`       | 4.6.7          | 4.6.7            | `upstream`              |                             |

Types can change: Chainguard keeps building more libraries, so one listed as
`upstream` today may be `chainguard-built` later, and new remediations raise
the `cgr.N` number. `./verify.sh` prints the current table. `ojdbc11` is
proprietary and stays `upstream`.

## 1. Build from upstream

```sh
java/build-upstream.sh
python/build-upstream.sh
javascript/build-upstream.sh
```

Each script builds into `<demo>/build/upstream/`, prints where every package
was downloaded from, and runs the app:

```
== Source: PyPI (upstream)
== URL:    https://pypi.org/simple/
== Downloaded 20 packages from:
     20  https://files.pythonhosted.org/packages/
```

## 2. Build from Chainguard Libraries

```sh
chainctl auth login

java/build-chainguard.sh
python/build-chainguard.sh
javascript/build-chainguard.sh
```

Each script builds into `<demo>/build/chainguard/` and runs the app, which
prints the same report as before:

```
== Source: libraries.cgr.dev (direct, chainctl session token)
== URL:    https://libraries.cgr.dev/python/simple/
==         https://libraries.cgr.dev/python-remediated/simple/ (remediated)
== Downloaded 20 packages from:
     13  https://libraries.cgr.dev/python/
      4  https://libraries.cgr.dev/python-upstream/
      3  https://libraries.cgr.dev/python-remediated/
```

How the remediated versions get selected differs by ecosystem.

**Python** needs no change to `requirements.txt`. The build adds Chainguard's
remediated index next to the main one, and `flask 3.1.2+cgr.1` both satisfies
the pin `Flask==3.1.2` and outranks the plain `3.1.2`.

**Java** remediations are opt-in by version. `pom.xml` has a
`chainguard-remediated` profile that sets `commons-io` to `2.11.0-0.cgr.2`;
the build turns it on with `-P chainguard-remediated` and adds the
`java-remediated` repository in `settings-chainguard.xml`.

**JavaScript** is migrated the way an existing project would be, starting from
the committed `package-lock.json` that was written against the npm registry.
The script runs these commands in a copy under `build/chainguard/` and echoes
each one:

```sh
chainctl auth configure-npm            # write .npmrc: registry URL and token
chainctl libraries update-hashes       # repoint the lockfile at Chainguard and add its checksums
chainctl libraries remediate           # list CVEs in the locked versions and the cgr.N builds that fix them
chainctl libraries remediate --apply   # pin those builds in package.json and the lockfile
npm ci
```

`update-hashes` is needed because Chainguard rebuilds packages from source, so
their checksums differ from the ones the lockfile recorded; without it
`npm ci` fails its integrity check. `remediate` reports 37 CVEs across
`axios`, `express` and `lodash` and replaces all three.

## 3. Verify what Chainguard built

```sh
./verify.sh                 # or: ./verify.sh java
```

This runs `chainctl libraries verify` on both builds of each demo and, for the
Chainguard build, prints the type of every direct dependency:

```
== javascript, chainguard build
   77 of 83 libraries verified as built by Chainguard

   Library    Version        Type
   ---------  -------------  ---------------------
   axios      1.7.9-cgr.20   chainguard-remediated
   chalk      6.0.1          chainguard-built
   commander  15.1.0         chainguard-built
   dayjs      1.11.23        upstream
   express    4.18.2-cgr.2   chainguard-remediated
   lodash     4.17.20-cgr.5  chainguard-remediated
   uuid       14.0.3         chainguard-built
   zod        4.6.7          upstream

   plus 75 transitive dependencies: 71 chainguard-built, 4 upstream
```

If you belong to more than one Chainguard organization, set `CG_ORG` (in your
shell or in `config.env`).

The upstream builds do not always verify at zero: some of what Chainguard
builds from source comes out identical to the public registry's file, and
verifies wherever it was downloaded from.

## Running the commands yourself

Everything the scripts do can be typed by hand. These are the same steps
without the wrappers, pulling directly from `libraries.cgr.dev`. Run each
block from this `build-apps/` directory. They build into the same `build/upstream/`
and `build/chainguard/` directories as the scripts, so `./verify.sh` works on
the result either way.

### Setup

```sh
chainctl auth login
export LIB_USER=_token
export LIB_PASS="$(chainctl auth token --audience=libraries.cgr.dev)"
export CG_ORG=example.com        # your Chainguard organization
```

`LIB_PASS` is a session token that expires within the hour; run the export
again if a later command returns a 401. To use a pull token instead, set
`LIB_USER` and `LIB_PASS` to its identity ID and token.

### Java

From upstream:

```sh
cd java
mvn -B -s settings-upstream.xml \
  -Dmaven.repo.local=build/upstream/m2 -Ddemo.out=build/upstream \
  clean package
java -cp "build/upstream/target/classes:build/upstream/target/lib/*" com.example.demo.App
cd ..
```

Maven's log shows every file as `Downloaded from central`.

From Chainguard. `settings-chainguard.xml` reads the four `LIB_` variables;
`-P` turns on the `pom.xml` profile that selects the remediated `commons-io`
and the settings profile that adds the remediated repository:

```sh
cd java
export LIB_URL=https://libraries.cgr.dev/java/
export LIB_REMEDIATED_URL=https://libraries.cgr.dev/java-remediated/
mvn -B -s settings-chainguard.xml \
  -P chainguard-remediated,chainguard-remediated-repo \
  -Dmaven.repo.local=build/chainguard/m2 -Ddemo.out=build/chainguard \
  clean package
java -cp "build/chainguard/target/classes:build/chainguard/target/lib/*" com.example.demo.App
ls build/chainguard/target/lib
cd ..
```

The log now shows `Downloaded from chainguard` and, for `commons-io`,
`Downloaded from chainguard-remediated`; `target/lib` holds
`commons-io-2.11.0-0.cgr.2.jar`.

If `java` is not on your `PATH`, `mvn -v` prints the JDK Maven uses on its
`runtime:` line; run `bin/java` from that directory.

### Python

From upstream:

```sh
cd python
python3 -m venv build/upstream/.venv
build/upstream/.venv/bin/pip install --no-cache-dir \
  --index-url https://pypi.org/simple/ -r requirements.txt
build/upstream/.venv/bin/python app.py
cd ..
```

From Chainguard, with the main index and the remediated index:

```sh
cd python
python3 -m venv build/chainguard/.venv
PIP_INDEX_URL="https://$LIB_USER:$LIB_PASS@libraries.cgr.dev/python/simple/" \
PIP_EXTRA_INDEX_URL="https://$LIB_USER:$LIB_PASS@libraries.cgr.dev/python-remediated/simple/" \
  build/chainguard/.venv/bin/pip install --no-cache-dir -r requirements.txt
build/chainguard/.venv/bin/python app.py
build/chainguard/.venv/bin/pip list | grep cgr
cd ..
```

The last command lists the three remediated packages: `Flask 3.1.2+cgr.1`,
`Jinja2 3.1.5+cgr.1` and `requests 2.32.5+cgr.1`. With a pull token, replace
any `/` in `LIB_USER` with `_` in these two URLs.

### JavaScript

From upstream, in a copy of the project so the committed files stay unchanged:

```sh
cd javascript
mkdir -p build/upstream
cp package.json package-lock.json app.js build/upstream/
cd build/upstream
npm ci --registry=https://registry.npmjs.org/
node app.js
cd ../../..
```

From Chainguard, migrating a second copy:

```sh
cd javascript
mkdir -p build/chainguard
cp package.json package-lock.json app.js build/chainguard/
cd build/chainguard

chainctl auth configure-npm            # write .npmrc: registry URL and token
chainctl libraries update-hashes       # repoint the lockfile at Chainguard and add its checksums
chainctl libraries remediate           # list CVEs and the cgr.N builds that fix them
chainctl libraries remediate --apply   # pin those builds in package.json and the lockfile
npm ci
node app.js

npm ls --depth=0
grep -o 'libraries.cgr.dev/javascript[a-z-]*/' package-lock.json | sort | uniq -c
cd ../../..
```

`npm ls` shows `axios@1.7.9-cgr.20`, `express@4.18.2-cgr.2` and
`lodash@4.17.20-cgr.5`. The `grep` counts lockfile entries by route:
`/javascript/` is built by Chainguard, `/javascript-upstream/` is passed
through from the npm registry.

### Verify

```sh
chainctl libraries verify --parent "$CG_ORG" --detailed java/build/chainguard/target/lib/*.jar
chainctl libraries verify --parent "$CG_ORG" --detailed python/build/chainguard/.venv
chainctl libraries verify --parent "$CG_ORG" --detailed javascript/build/chainguard/package-lock.json
```

Each library is reported as verified (built by Chainguard, including the
`cgr` versions) or not (passed through from upstream). Point the same commands
at `build/upstream/` to compare.

### Through a pull-through cache instead

Use the same commands with your repository manager's URLs and your login for
it in `LIB_USER` and `LIB_PASS`:

- **Java:** set `LIB_URL` to the cache's Java repository. If that repository
  already includes the remediated remote, drop `chainguard-remediated-repo`
  from `-P`; otherwise set `LIB_REMEDIATED_URL` to the remediated remote.
- **Python:** put the cache's `/simple/` URLs in `PIP_INDEX_URL` and
  `PIP_EXTRA_INDEX_URL`.
- **JavaScript:** instead of `chainctl auth configure-npm`, write `.npmrc`
  with `registry=<cache URL>` and the auth line your repository manager gives
  you, and run `chainctl libraries update-hashes --registry-url <cache URL>`.

## Choosing where the Chainguard build pulls from

Set `CG_SOURCE` in your shell, or copy `config.env.example` to `config.env`
and edit it. Every `build-chainguard.sh` reads the same settings.

### Directly from libraries.cgr.dev (default)

```sh
CG_SOURCE=direct java/build-chainguard.sh
```

With nothing else set, the build uses a short-lived token from your
`chainctl auth login` session. To use a pull token instead, for example on a
machine without `chainctl`, export the variables `chainctl` prints:

```sh
eval "$(chainctl auth pull-token --output env --repository=java)"
eval "$(chainctl auth pull-token --output env --repository=python)"
eval "$(chainctl auth pull-token --output env --repository=javascript)"
```

### Through a pull-through cache (Artifactory, Nexus)

Your repository manager needs one remote (proxy) repository per ecosystem with
`https://libraries.cgr.dev/java/`, `https://libraries.cgr.dev/python/` or
`https://libraries.cgr.dev/javascript/` as its upstream, authenticated with a
Chainguard pull token. For the remediated Java and Python builds it also needs
remotes for `https://libraries.cgr.dev/java-remediated/` and
`https://libraries.cgr.dev/python-remediated/`. Setting that up is covered in
Chainguard's global configuration guides for
[Java](https://edu.chainguard.dev/chainguard/libraries/java/global-configuration/),
[Python](https://edu.chainguard.dev/chainguard/libraries/python/global-configuration/) and
[JavaScript](https://edu.chainguard.dev/chainguard/libraries/javascript/global-configuration/).

Then point the demo at those repositories:

```sh
export CG_SOURCE=proxy

# JFrog Artifactory
export PROXY_JAVA_URL=https://example.jfrog.io/artifactory/java-all/
export PROXY_PYTHON_URL=https://example.jfrog.io/artifactory/api/pypi/python-all/simple/
export PROXY_JAVASCRIPT_URL=https://example.jfrog.io/artifactory/api/npm/javascript-all/

# or Sonatype Nexus
export PROXY_JAVA_URL=https://repo.example.com:8443/repository/java-all/
export PROXY_PYTHON_URL=https://repo.example.com:8443/repository/python-all/simple/
export PROXY_JAVASCRIPT_URL=https://repo.example.com:8443/repository/javascript-all/

# Your login for the repository manager. Omit both for anonymous access.
export PROXY_USERNAME=...
export PROXY_PASSWORD=...

java/build-chainguard.sh
```

- The Python URL must end in `/simple/`.
- If the Java and Python URLs are virtual or group repositories that already
  include the remediated remotes, nothing more is needed. If the remediated
  remotes are separate, set `PROXY_JAVA_REMEDIATED_URL` and
  `PROXY_PYTHON_REMEDIATED_URL` as well. Without either, the Java build fails
  to find `commons-io 2.11.0-0.cgr.2` and the Python build installs the
  unremediated versions.
- `PROXY_USERNAME` and `PROXY_PASSWORD` are your credentials for the
  repository manager, not for Chainguard; the manager holds the Chainguard
  pull token.
- `verify.sh` and the JavaScript `remediate` step still need
  `chainctl auth login`: they talk to Chainguard, wherever the packages are
  installed from. In proxy mode `update-hashes` runs with
  `--registry-url <your cache>`. If `remediate` cannot work with your cache,
  the script warns and builds without the remediations.

## What changes between the two builds

The application code is the same for both builds.

| Demo       | Upstream build                                       | Chainguard build                                                                    |
|------------|------------------------------------------------------|-------------------------------------------------------------------------------------|
| Java       | `settings-upstream.xml` (empty: Maven Central)       | `settings-chainguard.xml` mirrors every repository to Chainguard; `-P chainguard-remediated` |
| Python     | `PIP_INDEX_URL=https://pypi.org/simple/`             | `PIP_INDEX_URL` and `PIP_EXTRA_INDEX_URL` set to the Chainguard indexes             |
| JavaScript | `.npmrc` with `registry=https://registry.npmjs.org/` | `.npmrc` for Chainguard; lockfile and `package.json` rewritten by `chainctl`        |

Java and Python credentials stay in environment variables: the Maven settings
file refers to them and pip reads its index URLs from the environment. For
JavaScript, `chainctl auth configure-npm` writes the session token into
`build/chainguard/.npmrc`. That is how npm and `chainctl libraries remediate`
expect it; the token expires within the hour and `build/` is git-ignored.

## Notes

- Every build starts from an empty local cache (`build/<name>/m2`, a fresh
  virtual environment, a fresh npm cache) and ignores `~/.m2/settings.xml`
  and `pip.conf`; the registry in each build's own `.npmrc` overrides
  `~/.npmrc`. Cached packages would hide where a build really downloads from.
- Only the direct dependencies of the Java and Python demos are pinned.
  Transitive versions can differ slightly between the two builds, because
  Chainguard's upstream fallback holds back releases newer than its cooldown
  period (7 days by default).
- `javascript/package.json` and `package-lock.json` in this directory stay as
  the upstream versions. The migrated copies are in
  `javascript/build/chainguard/`; diff them to see what `chainctl` changed.
- The Java demo routes Maven plugins through Chainguard as well, which is why
  it reports several hundred downloads for nine libraries.

## Reset

```sh
rm -rf java/build python/build javascript/build
```
