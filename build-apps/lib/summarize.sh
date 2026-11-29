#!/usr/bin/env bash
# Prints where a finished build downloaded its packages from, read from the
# record each build tool leaves behind:
#   java        Maven's "Downloaded from" log lines   (<out>/build.log)
#   python      pip's installation report             (<out>/pip-report.json)
#   javascript  the "resolved" URLs in the lockfile   (<out>/package-lock.json)
#
#   summarize.sh <java|python|javascript> <build-output-dir>
set -euo pipefail

exec python3 -I - "$@" <<'EOF'
import collections, json, re, sys
from urllib.parse import urlsplit

eco, out = sys.argv[1], sys.argv[2]


def origin(url, segments=1):
    """scheme://host/first-path-segment(s)/, with any credentials removed."""
    u = urlsplit(url)
    host = u.hostname + (f":{u.port}" if u.port else "")
    path = [p for p in u.path.split("/") if p][:segments]
    return f"{u.scheme}://{host}/" + "".join(p + "/" for p in path)


sources = collections.Counter()
packages = []

if eco == "java":
    pattern = re.compile(r"Downloaded from (\S+): (\S+)")
    for line in open(f"{out}/build.log", encoding="utf-8", errors="replace"):
        m = pattern.search(line)
        if m:
            sources[f"{origin(m.group(2))}  (repository id: {m.group(1)})"] += 1
    unit = "files (jars, poms, plugins)"

elif eco == "python":
    report = json.load(open(f"{out}/pip-report.json"))
    for item in report["install"]:
        meta = item["metadata"]
        sources[origin(item["download_info"]["url"])] += 1
        packages.append(f"{meta['name']}=={meta['version']}")
    unit = "packages"

elif eco == "javascript":
    lock = json.load(open(f"{out}/package-lock.json"))
    tail = re.compile(r"/(@[^/]+/)?[^/]+/-/[^/]+\.tgz$")
    for path, entry in lock["packages"].items():
        if path and "resolved" in entry:
            u = urlsplit(entry["resolved"])
            host = u.hostname + (f":{u.port}" if u.port else "")
            sources[tail.sub("/", f"{u.scheme}://{host}{u.path}")] += 1
    unit = "packages"

else:
    sys.exit(f"unknown ecosystem: {eco}")

print(f"== Downloaded {sum(sources.values())} {unit} from:")
for src, n in sources.most_common():
    print(f"   {n:4d}  {src}")
if packages:
    print("== Installed: " + ", ".join(sorted(packages, key=str.lower)))
EOF
