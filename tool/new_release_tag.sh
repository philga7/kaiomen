#!/usr/bin/env bash
# Print the one new release version (no leading v) between two sorted tag lists.
# Each line is a ref such as refs/tags/v0.12.0. Annotated-tag peel lines must
# already be removed. Prints nothing when there is no new tag. Exits 2 when
# more than one new tag appears.
set -euo pipefail

before="${1:?before tag list}"
after="${2:?after tag list}"
mapfile -t lines < <(comm -13 "$before" "$after" | sed '/^$/d')
if [ "${#lines[@]}" -eq 0 ]; then
  exit 0
fi
if [ "${#lines[@]}" -ne 1 ]; then
  echo "Expected one new release tag" >&2
  printf '%s\n' "${lines[@]}" >&2
  exit 2
fi
tag="${lines[0]#refs/tags/}"
dir="$(cd "$(dirname "$0")" && pwd)"
exec "$dir/web_release_version.sh" "$tag"
