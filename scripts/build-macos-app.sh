#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP="$ROOT/dist/DeepSeek Harness.app"
STAGE="$ROOT/dist/.DeepSeek-Harness-stage-$RANDOM-$RANDOM.app"

# Two sessions can legitimately build in the same checkout around the same
# time (see CLAUDE.md's 多 Agent 并行) — without this lock, one run's cleanup
# sweep below could delete another run's in-progress stage dir, or its
# ".previous" backup mid-swap at the end. Waits rather than fails so both
# builds still complete; if a run is killed before its `trap` can fire, the
# stale "$ROOT/dist/.build.lock" it leaves behind is safe to `rmdir` by hand.
mkdir -p "$ROOT/dist"
LOCK_DIR="$ROOT/dist/.build.lock"
while ! mkdir "$LOCK_DIR" 2>/dev/null; do
  echo "Another build is in progress (lock: $LOCK_DIR) — waiting..." >&2
  sleep 2
done
trap 'rmdir "$LOCK_DIR" 2>/dev/null || true' EXIT

# Each run's STAGE dir has a fresh random suffix, so a run that gets killed or
# crashes mid-build leaves its stage dir (and a dangling "$APP.previous" from
# the swap below) behind forever — nothing else ever names it again to clean
# it up. Sweep those before staging a new build (safe now that the lock above
# rules out a concurrently running build owning one of these).
find "$ROOT/dist" -maxdepth 1 -name ".DeepSeek-Harness-stage-*.app" -exec rm -rf {} +
rm -rf "$APP.previous"

rm -rf "$STAGE"
mkdir -p "$STAGE/Contents/MacOS" "$STAGE/Contents/Resources"
swiftc -parse-as-library "$ROOT"/macos/DSHApp/*.swift -o "$STAGE/Contents/MacOS/DSH" -framework AppKit -framework SwiftUI
cp "$ROOT/macos/DSHApp/Info.plist" "$STAGE/Contents/Info.plist"
cp "$ROOT/macos/DSHApp/AppIcon.icns" "$STAGE/Contents/Resources/AppIcon.icns"
codesign --force --deep --sign - "$STAGE"
if [[ -e "$APP" ]]; then mv "$APP" "$APP.previous" 2>/dev/null || true; fi
mv "$STAGE" "$APP"
rm -rf "$APP.previous" 2>/dev/null || true
echo "Built lightweight app: $APP"
echo "App size: $(du -sh "$APP" | cut -f1)"
