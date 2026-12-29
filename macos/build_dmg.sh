#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
BUILD_DIR="$SCRIPT_DIR/build"
DIST_DIR="$ROOT_DIR/dist"
APP_NAME="BitTonic.app"
APP_DIR="$BUILD_DIR/$APP_NAME"
DMG_PATH="$DIST_DIR/BitTonic-macOS-arm64.dmg"
ICNS_PATH="$ROOT_DIR/assets/BitTonic.icns"

rm -rf "$BUILD_DIR"
mkdir -p "$APP_DIR/Contents/MacOS" "$APP_DIR/Contents/Resources" "$DIST_DIR"

echo "Building BitTonic (release)..."
swift build --package-path "$SCRIPT_DIR" -c release

cp "$SCRIPT_DIR/.build/release/BitTonic" "$APP_DIR/Contents/MacOS/BitTonic"
cp "$SCRIPT_DIR/Info.plist" "$APP_DIR/Contents/Info.plist"

if [ -d "$SCRIPT_DIR/Sources/BitTonicApp/Resources" ]; then
  cp -R "$SCRIPT_DIR/Sources/BitTonicApp/Resources/." "$APP_DIR/Contents/Resources/"
fi

# Bundle icon (use assets/BitTonic.icns if present, else generate from vector logo script)
if [ -f "$ICNS_PATH" ]; then
  cp "$ICNS_PATH" "$APP_DIR/Contents/Resources/AppIcon.icns"
elif [ -f "$ROOT_DIR/scripts/generate-icon.swift" ] && [ -f "$ROOT_DIR/scripts/make-icns.sh" ]; then
  LOGO_PNG="$BUILD_DIR/AppIcon.png"
  swift "$ROOT_DIR/scripts/generate-icon.swift" "$LOGO_PNG"
  bash "$ROOT_DIR/scripts/make-icns.sh" "$LOGO_PNG" "$APP_DIR/Contents/Resources/AppIcon.icns"
  rm -f "$LOGO_PNG"
fi

echo "Signing BitTonic (ad-hoc, free)..."
codesign --force --deep --sign - "$APP_DIR"

echo "Creating DMG at $DMG_PATH..."
rm -f "$DMG_PATH"
ln -s /Applications "$BUILD_DIR/Applications"
hdiutil create -volname "BitTonic" -srcfolder "$BUILD_DIR" -ov -format UDZO "$DMG_PATH"

# Reset stale local ad-hoc TCC permissions after rebuilding (skipped in CI)
if [ -z "${CI:-}" ] && command -v tccutil >/dev/null 2>&1; then
  echo "Resetting local permission entries for dev.bittonic.app..."
  tccutil reset Accessibility dev.bittonic.app >/dev/null 2>&1 || true
  tccutil reset ListenEvent dev.bittonic.app >/dev/null 2>&1 || true
fi

echo "Done: $DMG_PATH"
