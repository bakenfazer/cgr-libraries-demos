# Chainguard-Built & Chainguard Upstream-Fallback Libraries Demo

Six packages, downloaded twice: once from the public registries into
`upstream/`, once from Chainguard Libraries into `chainguard/`. Then
`chainctl libraries verify` shows which ones Chainguard actually built.

| Ecosystem  | Chainguard-built Examples                  | Upstream fallback Examples                     |
|------------|--------------------------------------------|------------------------------------------------|
| Java       | `org.springframework:spring-core:6.2.8`    | `com.oracle.database.jdbc:ojdbc11:23.26.0.0.0` |
| Python     | `requests==2.34.2`                         | `databricks-connect==18.2.9`                   |
| JavaScript | `axios@1.21.1`                             | `ag-grid-enterprise@36.3.0`                    |

Needs: `chainctl`, `curl`, `python3` with pip, `npm`, `jq`, `unzip`.

Copy and paste the commands below to run the tests, from this directory. Or
run the scripts, which do the same thing: `upstream/fetch.sh`,
`chainguard/fetch.sh`, then `verify.sh`.

## 0. Setup

```sh
mkdir -p upstream/{java,python,javascript} chainguard/{java,python,javascript}
```

## 1. Pull from upstream

Java, from Maven Central:

```sh
curl -fL -o upstream/java/spring-core-6.2.8.jar \
  https://repo1.maven.org/maven2/org/springframework/spring-core/6.2.8/spring-core-6.2.8.jar
curl -fL -o upstream/java/ojdbc11-23.26.0.0.0.jar \
  https://repo1.maven.org/maven2/com/oracle/database/jdbc/ojdbc11/23.26.0.0.0/ojdbc11-23.26.0.0.0.jar
```

Python, from PyPI:

```sh
python3 -m pip download --no-deps --only-binary=:all: --ignore-requires-python --no-cache-dir \
  --index-url https://pypi.org/simple/ \
  -d upstream/python requests==2.34.2 databricks-connect==18.2.9
```

JavaScript, from the npm registry:

```sh
npm pack axios@1.21.1 ag-grid-enterprise@36.3.0 \
  --registry=https://registry.npmjs.org/ \
  --pack-destination upstream/javascript
```

## 2. Pull the same packages from Chainguard

Log in and take a short-lived token for `libraries.cgr.dev`. It lives only in
this shell. `CG_ORG` is the organization with the Libraries entitlement; `verify`
needs it when you belong to more than one.

```sh
chainctl auth login
export CG_TOKEN=$(chainctl auth token --audience=libraries.cgr.dev)
export CG_ORG=example.com        # your Chainguard organization
```

Java:

```sh
curl -fL -u "_token:$CG_TOKEN" -o chainguard/java/spring-core-6.2.8.jar \
  https://libraries.cgr.dev/java/org/springframework/spring-core/6.2.8/spring-core-6.2.8.jar
curl -fL -u "_token:$CG_TOKEN" -o chainguard/java/ojdbc11-23.26.0.0.0.jar \
  https://libraries.cgr.dev/java/com/oracle/database/jdbc/ojdbc11/23.26.0.0.0/ojdbc11-23.26.0.0.0.jar
```

Python:

```sh
python3 -m pip download --no-deps --only-binary=:all: --ignore-requires-python --no-cache-dir \
  --index-url "https://_token:$CG_TOKEN@libraries.cgr.dev/python/simple/" \
  -d chainguard/python requests==2.34.2 databricks-connect==18.2.9
```

JavaScript:

```sh
npm pack axios@1.21.1 ag-grid-enterprise@36.3.0 \
  --registry=https://libraries.cgr.dev/javascript/ \
  "--//libraries.cgr.dev/:_authToken=$CG_TOKEN" \
  --pack-destination chainguard/javascript
```

## 3. Compare the bytes

```sh
shasum -a 256 {upstream,chainguard}/*/*
```

The fallback packages have the same checksum on both sides: Chainguard passed
the upstream file through. The Chainguard-built packages differ, because
Chainguard rebuilt them from source.

## 4. Verify what Chainguard built

Everything pulled from upstream: 0 of 6 verify.

```sh
chainctl libraries verify --parent $CG_ORG --detailed \
  upstream/java/*.jar upstream/python/*.whl upstream/javascript/*.tgz
```

Everything pulled from Chainguard: 3 of 6 verify. `spring-core`, `requests`
and `axios` report `Fully verified by Chainguard`; the three fallback packages
report 0%.

```sh
chainctl libraries verify --parent $CG_ORG --detailed \
  chainguard/java/*.jar chainguard/python/*.whl chainguard/javascript/*.tgz
```

`verify` always exits 0, and reports 0% if it has no credentials, so an
all-zero result on the `chainguard/` side means "check your login", not
"nothing was built".

## 5. See the SBOMs

`--output-attestations` saves the SBOM and provenance for each package that
verified. Nothing is written for the fallback packages.

```sh
chainctl libraries verify --parent $CG_ORG \
  chainguard/java/*.jar chainguard/python/*.whl chainguard/javascript/*.tgz \
  --output-attestations --output-dir attestations
find attestations -type f
```

```sh
jq '.creationInfo' attestations/org/springframework/spring-core/6.2.8/spring-core-6.2.8.spdx.json
jq '.creationInfo' attestations/requests/2.34.2/requests-2.34.2-py3-none-any.whl.sbom.spdx.json
jq '.creationInfo' attestations/axios/1.21.1/axios-sbom-1.21.1.spdx.json
```

Chainguard-built wheels also carry their SBOM inside the wheel. The first
command prints it; the second prints nothing, because that wheel came from
PyPI.

```sh
unzip -p chainguard/python/requests-2.34.2-py3-none-any.whl '*.dist-info/sboms/sbom.spdx.json' | jq '.creationInfo'
unzip -l chainguard/python/databricks_connect-18.2.9-py2.py3-none-any.whl | grep sboms
```

## Notes: proving a fallback package came through Chainguard

A fallback package is byte-identical to the public registry's copy, and nothing
inside the file records where it was downloaded from. The proof is in the
record of the download. These need `CG_TOKEN` from section 2.

### JavaScript: check the lockfile

The `resolved` URL of every entry names the route. `/javascript/` is a
Chainguard build, `/javascript-upstream/` is upstream fallback through
Chainguard, and a direct pull would say `registry.npmjs.org`.

```sh
mkdir -p notes/javascript && cd notes/javascript
npm init -y > /dev/null
npm install axios@1.21.1 ag-grid-enterprise@36.3.0 --package-lock-only --ignore-scripts \
  --registry=https://libraries.cgr.dev/javascript/ \
  "--//libraries.cgr.dev/:_authToken=$CG_TOKEN"
grep -E '"resolved".*/(axios|ag-grid-enterprise)-[0-9]' package-lock.json
cd ../..
```

### Python: download with `-v`

With `-v`, pip prints the URL it fetches each package from.
`/python/simple/` is a Chainguard build, `/python-upstream/simple/` is upstream
fallback through Chainguard, and a direct pull would say
`files.pythonhosted.org`. Without `-v` pip prints only file names.

```sh
python3 -m pip download -v --no-deps --only-binary=:all: --ignore-requires-python --no-cache-dir \
  --index-url "https://_token:$CG_TOKEN@libraries.cgr.dev/python/simple/" \
  -d notes/python requests==2.34.2 databricks-connect==18.2.9 | grep "Obtaining dependency information"
```

### Java: build and check the Maven log

Maven logs the repository and URL of every download. `notes/maven/` holds a
`pom.xml` with the two Java packages and a `settings.xml` that mirrors all
repositories to Chainguard. The empty local repository forces real downloads;
Maven logs nothing for artifacts already cached in `~/.m2`.

```sh
cd notes/maven
mvn -B -s settings.xml -Dmaven.repo.local=repo dependency:resolve \
  | grep -E 'Downloaded from .*/(spring-core-6.2.8|ojdbc11-23.26.0.0.0)\.jar'
cd ../..
```

Both jars log `Downloaded from chainguard: https://libraries.cgr.dev/java/...`.
Unlike npm and pip, Maven shows the same URL for a Chainguard build and a
fallback: the log proves the jar came through Chainguard and not Maven Central,
but only `chainctl libraries verify` tells you which of the two it is.

### Limits

These are records, not cryptographic proof. A lockfile or log can be edited,
and a repository manager such as Artifactory can rewrite the URLs. The control
that enforces it is configuration: make Chainguard the only registry your
builds can reach.

## Reset

```sh
rm -rf upstream/*/ chainguard/*/ attestations
rm -rf notes/javascript notes/python notes/maven/repo
```
