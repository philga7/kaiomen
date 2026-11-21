#!/usr/bin/env bash
# Print the semver for a web build, without a leading v.
#   tool/web_release_version.sh            latest v* tag reachable from HEAD
#   tool/web_release_version.sh v0.12.0    that tag
# pubspec.yaml stays 1.0.0+1. This script never reads it.
set -euo pipefail

raw="${1:-}"
if [ -z "$raw" ]; then
  if ! raw="$(git describe --tags --abbrev=0 --match 'v[0-9]*' HEAD 2>/dev/null)"; then
    echo "No reachable release tag. Refusing to use pubspec 1.0.0." >&2
    exit 1
  fi
fi
case "$raw" in
  v*) ;;
  *) raw="v$raw" ;;
esac
if [[ ! "$raw" =~ ^v(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]]; then
  echo "Release tag must look like v0.12.0, got: $raw" >&2
  exit 1
fi
printf '%s\n' "${raw#v}"
