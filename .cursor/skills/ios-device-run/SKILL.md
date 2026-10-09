---
name: ios-device-run
description: >-
  Builds a release Kindling app and installs/launches it on a physical iPhone
  with devicectl, bypassing `flutter run`'s slow wireless debugger attach. Use
  when the user wants to try the app on their iPhone, says `flutter run` hangs
  or "Xcode is taking longer than expected to start debugging", or reports
  "Could not find the built application bundle at build/ios/iphoneos/Runner.app".
---

# iOS device run

Wireless `flutter run` on iOS 26+/Xcode beta often stalls at **Installing and launching…** while Xcode attaches the debugger, then gives up after ~6 minutes. Release builds need no debugger, and `devicectl` installs in seconds.

## Pick the path

| Need | Do |
|------|----|
| Try the app / manual QA on the phone (no hot reload) | Run the script below |
| Hot reload, breakpoints, logs | USB cable + `flutter run -d <device>` (wired attach is fast) |

Check out the branch the user wants to test before building.

## Run

```bash
.cursor/skills/ios-device-run/scripts/install-release.sh
```

The script:

1. Picks the only paired physical iPhone from `xcrun devicectl list devices` (override with `--device <udid>` or `KINDLING_IOS_DEVICE`).
2. Kills a stale `devicectl … process launch` / orphaned `lldb` left by a timed-out `flutter run`; these hold the device.
3. Runs `flutter build ios --release` (~3 min; `--no-build` reuses the last build).
4. Installs the newest of `build/ios/iphoneos/Runner.app` and `build/ios/Release-iphoneos/Runner.app`. Some Xcode versions only write the latter, which makes `flutter run --release` fail with "Could not find the built application bundle".
5. Launches the app. If the phone is locked it still exits 0 and says to unlock and tap the icon.

Run the build in the background and check its output; don't block for minutes.

## When it fails

- **No paired physical iPhone found**: phone must be unlocked, on the same Wi-Fi (or USB), and trusted in Xcode › Devices.
- **Several iPhones found**: rerun with `--device` using a UDID from the printed list.
- **Signing errors during build**: open `ios/Runner.xcworkspace` in Xcode once to refresh the team/provisioning, then rerun.
- **`flutter run` left Xcode open** after a timeout: ask before quitting it (the user may have work open); the script does not touch Xcode.

## Notes

- Release builds can't hot reload and don't stream `print` logs; Hive data on the device persists across reinstalls (delete the app to reset).
- Re-check steps 2 and 4 after moving to a stable Xcode; they work around Xcode-beta behavior and may become unnecessary.
