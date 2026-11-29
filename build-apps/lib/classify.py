#!/usr/bin/env python3
"""Turns `chainctl libraries verify --detailed -o json` (on stdin) into a
coverage line and, for the Chainguard build, a table of the demo's direct
dependencies with the type of each.

    classify.py <java|python|javascript> <upstream|chainguard>

A library is "verified" when chainctl finds Chainguard's attestation or
signature for the exact artifact. The type follows from that and the version:

    verified, version carries a cgr suffix   chainguard-remediated
    verified                                 chainguard-built
    not verified                             upstream
"""

import json
import pathlib
import re
import sys

eco, build = sys.argv[1], sys.argv[2]
demo = pathlib.Path(__file__).resolve().parent.parent / eco
out = demo / "build" / build

try:
    report = json.load(sys.stdin)
except json.JSONDecodeError:
    sys.exit(1)


def norm(name):
    return re.sub(r"[-_.]+", "-", name).lower()


# (name, version) -> verified, for everything chainctl inspected
found = {}
if eco == "java":
    for r in report["results"]:
        # commons-io-2.11.0-0.cgr.2.jar -> commons-io, 2.11.0-0.cgr.2
        m = re.match(r"(.+?)-(\d.*)\.jar$", pathlib.Path(r["artifact"]).name)
        if m:
            found[(m.group(1), m.group(2))] = r["artifactVerificationCoverage"] == 100
else:
    sep = "==" if eco == "python" else "@"
    for r in report.get("nestedResults", []):
        name, _, version = r["coordinates"].rpartition(sep)
        found[(norm(name), version)] = r["verificationCoverage"] == 100

# the demo's direct dependencies, from its dependency file
if eco == "java":
    pom = (demo / "pom.xml").read_text()
    deps = pom[pom.index("<dependencies>") : pom.index("</dependencies>")]
    direct = re.findall(r"<artifactId>([^<]+)</artifactId>", deps)
elif eco == "python":
    lines = (demo / "requirements.txt").read_text().splitlines()
    direct = [l.split("==")[0].strip() for l in lines if l.strip() and not l.startswith("#")]
else:
    direct = list(json.loads((out / "package.json").read_text())["dependencies"])
    lock = json.loads((out / "package-lock.json").read_text())
key = (lambda n: n) if eco == "java" else norm


def kind(version, verified):
    if not verified:
        return "upstream"
    return "chainguard-remediated" if "cgr" in version else "chainguard-built"


verified = sum(found.values())
print(f"   {verified} of {len(found)} libraries verified as built by Chainguard")

if build == "chainguard":
    rows = []
    for name in sorted(direct, key=str.lower):
        hits = [(v, ok) for (n, v), ok in found.items() if n == key(name)]
        if eco == "javascript":
            # npm can install further copies at other versions for transitive
            # use; the direct dependency is the one at the top of node_modules.
            top = lock["packages"][f"node_modules/{name}"]["version"]
            hits = [h for h in hits if h[0] == top]
        version, ok = hits[0] if hits else ("?", False)
        rows.append((name, version, kind(version, ok)))
    w1 = max(len(r[0]) for r in rows + [("Library",)])
    w2 = max(len(r[1]) for r in rows + [("", "Version")])
    print()
    print(f"   {'Library'.ljust(w1)}  {'Version'.ljust(w2)}  Type")
    print(f"   {'-' * w1}  {'-' * w2}  {'-' * 21}")
    for name, version, k in rows:
        print(f"   {name.ljust(w1)}  {version.ljust(w2)}  {k}")
    shown = {(key(n), v) for n, v, _ in rows}
    rest = [kind(v, ok) for (n, v), ok in found.items() if (n, v) not in shown]
    if rest:
        counts = ", ".join(f"{rest.count(k)} {k}" for k in
                           ("chainguard-remediated", "chainguard-built", "upstream") if rest.count(k))
        print(f"\n   plus {len(rest)} transitive dependencies: {counts}")
