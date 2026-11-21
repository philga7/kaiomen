#!/usr/bin/env bash
# Stamp build/web/version.json with the commit this build came from.
# Flutter already writes that file from pubspec.yaml (1.0.0+1 today).
# Pass a version and build number to report the release instead:
#   tool/write_web_build_sha.sh <sha> <version> <build-number>
# VERSION_JSON_PATH overrides the file (tests). The sha field is how smoke tells builds apart.
set -euo pipefail

sha="${1:-}"
version="${2:-}"
build_number="${3:-}"
if [ -z "$sha" ]; then
  sha="$(git rev-parse HEAD)"
fi
if [[ ! "$sha" =~ ^[0-9a-f]{40}$ ]]; then
  echo "Commit SHA must be 40 hex characters" >&2
  exit 1
fi
if [ -n "$version" ] || [ -n "$build_number" ]; then
  if [[ ! "$version" =~ ^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]]; then
    echo "Version must look like 0.12.0" >&2
    exit 1
  fi
  if [[ ! "$build_number" =~ ^(0|[1-9][0-9]*)$ ]]; then
    echo "Build number must be an integer" >&2
    exit 1
  fi
fi

root="$(cd "$(dirname "$0")/.." && pwd)"
file="${VERSION_JSON_PATH:-$root/build/web/version.json}"
if [ ! -f "$file" ]; then
  echo "Missing $file. Run flutter build web --release first." >&2
  exit 1
fi

SHA="$sha" VERSION="$version" BUILD_NUMBER="$build_number" FILE="$file" python3 - <<'PY'
import json
import os
from pathlib import Path

path = Path(os.environ["FILE"])
data = json.loads(path.read_text())
version = os.environ["VERSION"]
build_number = os.environ["BUILD_NUMBER"]
if version or build_number:
    data["version"] = version
    data["build_number"] = build_number
data["sha"] = os.environ["SHA"]
allowed = ["app_name", "version", "build_number", "package_name", "sha"]
extra = [key for key in data if key not in allowed]
if extra:
    fields = ", ".join(extra)
    raise SystemExit(
        "version.json has unexpected fields: "
        f"{fields}. Update the allow-list in tool/write_web_build_sha.sh."
    )
ordered = {key: data[key] for key in allowed if key in data}
path.write_text(json.dumps(ordered, indent=2) + "\n")
PY
