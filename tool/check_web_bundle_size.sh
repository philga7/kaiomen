#!/usr/bin/env bash
# Warn when the web app's main script is more than 10% over the committed baseline.
#   tool/check_web_bundle_size.sh [file]
# The file defaults to build/web/main.dart.js. The baseline is the byte count in
# web_bundle_baseline, beside this script. It is fixed, not the last build, so slow
# growth adds up. A pull request that adds weight on purpose raises it.
# A warning still exits 0. Only a missing file or a bad baseline exits 1.
set -euo pipefail

dir="$(cd "$(dirname "$0")" && pwd)"
file="${1:-$dir/../build/web/main.dart.js}"
baseline_file="$dir/web_bundle_baseline"

if [ ! -f "$file" ]; then
  echo "Missing $file. Run flutter build web --release first." >&2
  exit 1
fi
if [ ! -f "$baseline_file" ]; then
  echo "Missing tool/web_bundle_baseline" >&2
  exit 1
fi
baseline="$(cat "$baseline_file")"
baseline="${baseline%$'\r'}"
if [[ ! "$baseline" =~ ^[1-9][0-9]*$ ]]; then
  echo "tool/web_bundle_baseline must be one line with a byte count above 0" >&2
  exit 1
fi

size=$(($(wc -c <"$file")))
diff=$((size - baseline))
sign="+"
if [ "$diff" -lt 0 ]; then
  sign="-"
fi
# Hundredths of a percent, for display only.
change=$((${diff#-} * 10000 / baseline))
percent="$(printf '%s%d.%02d%%' "$sign" $((change / 100)) $((change % 100)))"
name="$(basename "$file")"

echo "$name: $size bytes, baseline $baseline bytes, change $percent"

if [ $((size * 10)) -gt $((baseline * 11)) ]; then
  warning="$name is $size bytes, more than 10% over the baseline of $baseline bytes ($percent). If the extra weight is on purpose, set tool/web_bundle_baseline to $size in this pull request."
  echo "::warning::$warning"
  if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
    echo "$warning" >>"$GITHUB_STEP_SUMMARY"
  fi
fi
