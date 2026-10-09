#!/usr/bin/env bash
# Build a release app bundle and install/launch it on a physical iPhone via
# devicectl, bypassing `flutter run`'s debugger attach.
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: install-release.sh [--no-build] [--device <udid-or-identifier>]

  --no-build   Reuse the last release build instead of running
               `flutter build ios --release`.
  --device     Target device. Defaults to $KINDLING_IOS_DEVICE, else the
               only paired physical iOS device devicectl reports.
EOF
}

build=1
device="${KINDLING_IOS_DEVICE:-}"
while [[ $# -gt 0 ]]; do
  case "$1" in
    --no-build) build=0 ;;
    --device) device="${2:?--device needs a value}"; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown argument: $1" >&2; usage >&2; exit 2 ;;
  esac
  shift
done

cd "$(git rev-parse --show-toplevel)"

if [[ -z "$device" ]]; then
  devices_json="$(mktemp)"
  trap 'rm -f "$devices_json"' EXIT
  xcrun devicectl list devices --json-output "$devices_json" >/dev/null
  # Simulators and paired watches report transportType "sameMachine".
  physical="$(python3 - "$devices_json" <<'PY'
import json, sys
devices = json.load(open(sys.argv[1]))["result"]["devices"]
for d in devices:
    hw, conn = d["hardwareProperties"], d["connectionProperties"]
    if (hw.get("platform") == "iOS"
            and conn.get("pairingState") == "paired"
            and conn.get("transportType") not in (None, "sameMachine")):
        print(f'{hw.get("udid") or d["identifier"]}\t{d["deviceProperties"].get("name", "?")}')
PY
)"
  count="$(printf '%s' "$physical" | grep -c . || true)"
  if [[ "$count" -eq 0 ]]; then
    echo "No paired physical iPhone found. Connect it (USB or same Wi-Fi) and trust this Mac." >&2
    exit 1
  fi
  if [[ "$count" -gt 1 ]]; then
    echo "Several iPhones found; pass --device or set KINDLING_IOS_DEVICE:" >&2
    printf '%s\n' "$physical" >&2
    exit 1
  fi
  device="$(cut -f1 <<<"$physical")"
  echo "Device: $(cut -f2 <<<"$physical") ($device)"
fi

# A timed-out `flutter run` can leave a launch + lldb holding the device.
pkill -f "devicectl device process launch --device $device" 2>/dev/null || true
for pid in $(pgrep -f "Developer/usr/bin/lldb" || true); do
  [[ "$(ps -o ppid= -p "$pid" | tr -d ' ')" == "1" ]] && kill "$pid" 2>/dev/null || true
done

if [[ "$build" -eq 1 ]]; then
  flutter build ios --release
fi

# Flutter expects build/ios/iphoneos; some Xcode versions leave only
# build/ios/Release-iphoneos. Take whichever bundle is newest.
app=""
for candidate in build/ios/iphoneos/Runner.app build/ios/Release-iphoneos/Runner.app; do
  if [[ -d "$candidate" && ( -z "$app" || "$candidate" -nt "$app" ) ]]; then
    app="$candidate"
  fi
done
if [[ -z "$app" ]]; then
  echo "No release Runner.app under build/ios. Run without --no-build." >&2
  exit 1
fi
bundle_id="$(/usr/libexec/PlistBuddy -c 'Print CFBundleIdentifier' "$app/Info.plist")"
echo "Installing $app ($bundle_id, built $(stat -f '%Sm' "$app"))"

xcrun devicectl device install app --device "$device" "$app" >/dev/null
echo "Installed."

if launch_output="$(xcrun devicectl device process launch --device "$device" \
    --terminate-existing "$bundle_id" 2>&1)"; then
  echo "Launched $bundle_id."
elif grep -q "Locked" <<<"$launch_output"; then
  echo "Phone is locked: unlock it and tap the app icon to open the new build."
else
  printf '%s\n' "$launch_output" >&2
  echo "Install succeeded but launch failed; open the app on the phone manually." >&2
  exit 1
fi
