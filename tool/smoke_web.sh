#!/usr/bin/env bash
# Smoke the Flutter web app.
#   tool/smoke_web.sh              local build/web (built if missing)
#   tool/smoke_web.sh <base-url>   that origin, after its version.json sha matches
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"

url="${1:-${SMOKE_BASE_URL:-}}"
# A remote preview is behind Cloudflare Access; the CI service token gets through (KIN-155).
if [ -n "$url" ] && { [ -z "${CF_ACCESS_CLIENT_ID:-}" ] || [ -z "${CF_ACCESS_CLIENT_SECRET:-}" ]; }; then
  echo "Preview URL is set and CF_ACCESS_CLIENT_ID or CF_ACCESS_CLIENT_SECRET is unset. Smoking the local build."
  url=""
fi

if [ -z "$url" ]; then
  echo "Smoking local build/web"
  if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
    echo "Smoking local build/web" >> "$GITHUB_STEP_SUMMARY"
  fi
  unset SMOKE_BASE_URL || true
  unset CF_ACCESS_CLIENT_ID CF_ACCESS_CLIENT_SECRET || true
  if [ ! -f build/web/main.dart.js ]; then
    flutter build web --release
  fi
  if ! python3 - <<'PY'
import json
from pathlib import Path
path = Path("build/web/version.json")
data = json.loads(path.read_text()) if path.exists() else {}
sha = data.get("sha")
raise SystemExit(0 if isinstance(sha, str) and len(sha) == 40 else 1)
PY
  then
    tool/write_web_build_sha.sh "${SMOKE_EXPECT_SHA:-$(git rev-parse HEAD)}"
  fi
else
  echo "Smoking preview $url"
  if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
    echo "Smoking preview $url" >> "$GITHUB_STEP_SUMMARY"
  fi
  export SMOKE_BASE_URL="$url"
fi

cd tool/smoke
if [ ! -d node_modules ]; then
  npm ci
fi
npx playwright install chromium >/dev/null
npx playwright install webkit >/dev/null 2>&1 || echo "WebKit install failed; Chromium still runs"
npm test
cd "$root"
node tool/smoke/smoke.mjs
