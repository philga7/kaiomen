#!/usr/bin/env bash
# Stamp build/web/version.json with the commit this build came from.
# Flutter already writes that file. The sha field is how smoke tells builds apart.
set -euo pipefail

sha="${1:-}"
if [ -z "$sha" ]; then
  sha="$(git rev-parse HEAD)"
fi
if [[ ! "$sha" =~ ^[0-9a-f]{40}$ ]]; then
  echo "Commit SHA must be 40 hex characters" >&2
  exit 1
fi

root="$(cd "$(dirname "$0")/.." && pwd)"
file="$root/build/web/version.json"
if [ ! -f "$file" ]; then
  echo "Missing $file. Run flutter build web --release first." >&2
  exit 1
fi

SHA="$sha" FILE="$file" python3 - <<'PY'
import json
import os
from pathlib import Path

path = Path(os.environ["FILE"])
data = json.loads(path.read_text())
data["sha"] = os.environ["SHA"]
path.write_text(json.dumps(data, indent=2) + "\n")
PY
