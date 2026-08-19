#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP="${APP_PATH:-$ROOT/dist/DeepSeek Harness.app}"
DMG="${DMG_PATH:-$ROOT/dist/DeepSeek-Harness-lightweight.dmg}"
STAGE="$(mktemp -d)"

cleanup() { rm -rf "$STAGE"; }
trap cleanup EXIT

[[ "$(uname -s)" == "Darwin" ]] || { echo "DMG packaging requires macOS." >&2; exit 1; }
command -v hdiutil >/dev/null || { echo "hdiutil is required." >&2; exit 1; }
command -v ditto >/dev/null || { echo "ditto is required." >&2; exit 1; }
[[ -d "$APP" ]] || { echo "Built app not found: $APP" >&2; exit 1; }

mkdir -p "$(dirname "$DMG")"
ditto "$APP" "$STAGE/DeepSeek Harness.app"
ln -s /Applications "$STAGE/Applications"
rm -f "$DMG"
hdiutil create \
  -volname "DeepSeek Harness" \
  -srcfolder "$STAGE" \
  -format UDZO \
  -ov \
  "$DMG"

echo "Built DMG: $DMG"
echo "DMG size: $(du -sh "$DMG" | cut -f1)"
