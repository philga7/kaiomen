#!/usr/bin/env bash
# Cursor Cloud Agent Build install step (.cursor/environment.json). Cursor
# re-runs it on every Build, possibly on previously prepared disk, so it must
# stay idempotent. See AGENTS.md § Running in a Cloud Agent.
set -euo pipefail

FLUTTER_VERSION=3.44.5
FLUTTER_HOME="$HOME/flutter"

if [ "$(git -C "$FLUTTER_HOME" describe --tags --exact-match 2>/dev/null || true)" != "$FLUTTER_VERSION" ]; then
  rm -rf "$FLUTTER_HOME"
  git clone --depth 1 --branch "$FLUTTER_VERSION" https://github.com/flutter/flutter.git "$FLUTTER_HOME"
fi
export PATH="$FLUTTER_HOME/bin:$PATH"

flutter config --no-analytics >/dev/null
flutter --version
flutter pub get
